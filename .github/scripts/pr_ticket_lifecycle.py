#!/usr/bin/env python3
"""Synchronize RPG ticket and pull request items with user Project #1."""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Any

REPOSITORY_OWNER = "phelip-roberto"
REPOSITORY_NAME = "tatics-game"
REPOSITORY_FULL_NAME = f"{REPOSITORY_OWNER}/{REPOSITORY_NAME}"
PROJECT_OWNER = "phelip-roberto"
PROJECT_NUMBER = 1

REFERENCE_PATTERN = re.compile(
    rf"\b(Closes|Refs)\s+(?:{re.escape(REPOSITORY_FULL_NAME)})?#(\d+)\b",
    re.IGNORECASE,
)
RPG_ISSUE_TITLE_PATTERN = re.compile(r"^RPG-(\d{3})\s+—\s+")
NO_TICKET_PATTERN = re.compile(r"\[NO-TICKET\]", re.IGNORECASE)

LOOKUP_QUERY = """
query($owner: String!, $repo: String!, $issueNumber: Int!, $pullRequestNumber: Int!,
      $projectOwner: String!, $projectNumber: Int!) {
  repository(owner: $owner, name: $repo) {
    issue(number: $issueNumber) {
      number
      title
      repository { nameWithOwner }
      projectItems(first: 100) {
        nodes {
          id
          project { id }
          fieldValues(first: 100) {
            nodes {
              ... on ProjectV2ItemFieldSingleSelectValue {
                name
                optionId
                field {
                  ... on ProjectV2SingleSelectField { id name }
                }
              }
            }
          }
        }
      }
    }
    pullRequest(number: $pullRequestNumber) {
      number
      projectItems(first: 100) {
        nodes {
          id
          project { id }
          fieldValues(first: 100) {
            nodes {
              ... on ProjectV2ItemFieldSingleSelectValue {
                name
                optionId
                field {
                  ... on ProjectV2SingleSelectField { id name }
                }
              }
            }
          }
        }
      }
    }
  }
  user(login: $projectOwner) {
    projectV2(number: $projectNumber) {
      id
      fields(first: 100) {
        nodes {
          ... on ProjectV2SingleSelectField {
            id
            name
            options { id name }
          }
        }
      }
    }
  }
}
"""

UPDATE_STATUS_MUTATION = """
mutation($projectId: ID!, $itemId: ID!, $fieldId: ID!, $optionId: String!) {
  updateProjectV2ItemFieldValue(input: {
    projectId: $projectId
    itemId: $itemId
    fieldId: $fieldId
    value: { singleSelectOptionId: $optionId }
  }) {
    projectV2Item { id }
  }
}
"""


class LifecycleError(RuntimeError):
    """Raised for invalid configuration or failed GitHub API operations."""


@dataclass(frozen=True)
class IssueReference:
    number: int
    keyword: str


@dataclass(frozen=True)
class StatusTarget:
    issue_number: int
    status: str
    close_issue: bool


def parse_issue_references(title: str, body: str) -> list[IssueReference]:
    if NO_TICKET_PATTERN.search(title):
        return []

    clean_body = re.sub(r"(?s)<!--.*?-->", " ", body)
    fence = chr(96) * 3
    clean_body = re.sub(
        r"(?s)" + re.escape(fence) + r".*?" + re.escape(fence),
        " ",
        clean_body,
    )
    mark = re.escape(chr(96))
    clean_body = re.sub(mark + r"[^" + mark + r"]*" + mark, " ", clean_body)

    references: list[IssueReference] = []
    seen: set[tuple[int, str]] = set()
    for match in REFERENCE_PATTERN.finditer(clean_body):
        reference = IssueReference(
            number=int(match.group(2)),
            keyword=match.group(1).lower(),
        )
        key = (reference.number, reference.keyword)
        if key not in seen:
            references.append(reference)
            seen.add(key)
    return references


def targets_for_event(
    action: str,
    merged: bool,
    references: list[IssueReference],
) -> list[StatusTarget]:
    if action in {"opened", "reopened", "ready_for_review"}:
        status = "In review"
        eligible = references
        close_issue = False
    elif action == "closed" and merged:
        status = "Done"
        eligible = [ref for ref in references if ref.keyword == "closes"]
        close_issue = True
    else:
        return []

    targets: dict[int, StatusTarget] = {}
    for reference in eligible:
        targets.setdefault(
            reference.number,
            StatusTarget(reference.number, status, close_issue),
        )
    return list(targets.values())


def is_valid_rpg_issue(issue_number: int, title: str, repository: str) -> bool:
    match = RPG_ISSUE_TITLE_PATTERN.match(title)
    return (
        repository.casefold() == REPOSITORY_FULL_NAME.casefold()
        and match is not None
        and int(match.group(1)) == issue_number
    )


def _run_gh(arguments: list[str], token: str) -> subprocess.CompletedProcess[str]:
    environment = os.environ.copy()
    environment["GH_TOKEN"] = token
    return subprocess.run(
        ["gh", *arguments],
        capture_output=True,
        text=True,
        check=False,
        env=environment,
    )


def run_graphql(query: str, token: str, variables: dict[str, Any]) -> dict[str, Any]:
    if not token:
        raise LifecycleError(
            "PROJECTS_TOKEN is missing. Add a classic personal access token "
            "with project and repo scopes as a repository Actions secret."
        )

    arguments = ["api", "graphql", "-f", f"query={query}"]
    for name, value in variables.items():
        flag = "-F" if isinstance(value, int) else "-f"
        arguments.extend([flag, f"{name}={value}"])
    result = _run_gh(arguments, token)
    if result.returncode != 0:
        detail = (result.stderr or result.stdout).strip().replace(token, "[redacted]")
        detail = re.sub(r"[\r\n]+", " ", detail)
        raise LifecycleError(
            "GitHub Projects GraphQL request failed. Check PROJECTS_TOKEN "
            "access to the user-owned project and repository. "
            f"{detail}"
        )

    try:
        payload = json.loads(result.stdout)
    except json.JSONDecodeError as error:
        raise LifecycleError("GitHub GraphQL returned invalid JSON.") from error
    if payload.get("errors"):
        raise LifecycleError(
            "GitHub Projects GraphQL returned errors: "
            + json.dumps(payload["errors"], ensure_ascii=False)
        )
    return payload.get("data", {})


def close_repository_issue(issue_number: int, token: str) -> None:
    if not token:
        raise LifecycleError(
            "GITHUB_TOKEN is unavailable; issues: write is required to close "
            f"issue #{issue_number}."
        )
    result = _run_gh(
        [
            "api",
            f"repos/{REPOSITORY_FULL_NAME}/issues/{issue_number}",
            "--method",
            "PATCH",
            "-f",
            "state=closed",
        ],
        token,
    )
    if result.returncode != 0:
        detail = (result.stderr or result.stdout).strip().replace(token, "[redacted]")
        detail = re.sub(r"[\r\n]+", " ", detail)
        raise LifecycleError(
            f"Could not close issue #{issue_number}. "
            f"Check the workflow issues: write permission. {detail}"
        )
    try:
        issue = json.loads(result.stdout)
    except json.JSONDecodeError as error:
        raise LifecycleError(
            f"GitHub returned invalid JSON while closing issue #{issue_number}."
        ) from error
    if issue.get("state") != "closed":
        raise LifecycleError(f"GitHub did not close issue #{issue_number}.")
    print(f"Issue #{issue_number} is closed.")


def synchronize_issue(
    target: StatusTarget,
    pull_request_number: int,
    projects_token: str,
    github_token: str,
) -> None:
    variables: dict[str, Any] = {
        "owner": REPOSITORY_OWNER,
        "repo": REPOSITORY_NAME,
        "issueNumber": target.issue_number,
        "pullRequestNumber": pull_request_number,
        "projectOwner": PROJECT_OWNER,
        "projectNumber": PROJECT_NUMBER,
    }
    data = run_graphql(LOOKUP_QUERY, projects_token, variables)
    issue = (data.get("repository") or {}).get("issue")
    project = (data.get("user") or {}).get("projectV2")
    if issue is None:
        print(
            f"::warning::Referenced issue #{target.issue_number} was not found "
            "in the repository; skipping."
        )
        return

    repository = (issue.get("repository") or {}).get("nameWithOwner", "")
    if not is_valid_rpg_issue(target.issue_number, issue.get("title", ""), repository):
        print(
            f"::notice::Issue #{target.issue_number} is not a matching RPG "
            "ticket; skipping."
        )
        return

    print(
        f"Issue #{target.issue_number} is referenced; "
        f"target status: {target.status}."
    )
    if project is None:
        raise LifecycleError(
            f"Could not retrieve user Project #{PROJECT_NUMBER}; "
            "check PROJECTS_TOKEN project access."
        )

    if target.close_issue:
        close_repository_issue(target.issue_number, github_token)

    project_id = project.get("id")
    fields = (project.get("fields") or {}).get("nodes", [])
    status_field = next(
        (field for field in fields if field.get("name") == "Status"),
        None,
    )
    if status_field is None:
        raise LifecycleError(
            f"Project #{PROJECT_NUMBER} has no Status single-select field."
        )
    option = next(
        (
            value
            for value in status_field.get("options", [])
            if value.get("name") == target.status
        ),
        None,
    )
    if option is None:
        raise LifecycleError(
            f"Project Status option {target.status!r} is missing."
        )

    issue_project_item = next(
        (
            item
            for item in (issue.get("projectItems") or {}).get("nodes", [])
            if (item.get("project") or {}).get("id") == project_id
        ),
        None,
    )
    if issue_project_item is None:
        print(
            f"::warning::Issue #{target.issue_number} is not in Project "
            f"#{PROJECT_NUMBER}; its status was not changed."
        )
    else:
        _set_project_item_status(
            issue_project_item,
            project_id,
            status_field["id"],
            option["id"],
            target.status,
            f"Issue #{target.issue_number}",
            projects_token,
        )

    pull_request = (data.get("repository") or {}).get("pullRequest")
    if pull_request is None:
        print(f"::warning::Pull request #{pull_request_number} was not found; skipping its status.")
        return
    pull_request_project_item = next(
        (
            item
            for item in (pull_request.get("projectItems") or {}).get("nodes", [])
            if (item.get("project") or {}).get("id") == project_id
        ),
        None,
    )
    if pull_request_project_item is None:
        print(
            f"::warning::Pull request #{pull_request_number} is not in Project "
            f"#{PROJECT_NUMBER}; its status was not changed."
        )
        return
    _set_project_item_status(
        pull_request_project_item,
        project_id,
        status_field["id"],
        option["id"],
        target.status,
        f"Pull request #{pull_request_number}",
        projects_token,
    )


def _set_project_item_status(
    project_item: dict[str, Any],
    project_id: str,
    field_id: str,
    option_id: str,
    target_status: str,
    label: str,
    projects_token: str,
) -> None:
    current_status = next(
        (
            value.get("name")
            for value in (project_item.get("fieldValues") or {}).get("nodes", [])
            if (value.get("field") or {}).get("id") == field_id
        ),
        None,
    )
    if current_status == target_status:
        print(f"{label} already has status {target_status}; no update needed.")
        return
    run_graphql(
        UPDATE_STATUS_MUTATION,
        projects_token,
        {
            "projectId": project_id,
            "itemId": project_item["id"],
            "fieldId": field_id,
            "optionId": option_id,
        },
    )
    previous = current_status or "(unset)"
    print(f"{label}: project status {previous} -> {target_status}.")


def process_pull_request_event(
    action: str,
    merged: bool,
    title: str,
    body: str,
    projects_token: str,
    github_token: str,
    pull_request_number: int = 0,
) -> None:
    references = parse_issue_references(title, body)
    targets = targets_for_event(action, merged, references)
    if not targets:
        print(
            f"No actionable RPG issue references for PR action {action!r}; "
            "no ticket status changed."
        )
        return
    if not projects_token:
        raise LifecycleError(
            "PROJECTS_TOKEN is missing. Add a classic personal access token "
            "with project and repo scopes as a repository Actions secret."
        )
    for target in targets:
        synchronize_issue(
            target,
            pull_request_number,
            projects_token,
            github_token,
        )


def main() -> int:
    event_path = os.environ.get("GITHUB_EVENT_PATH", "")
    if not event_path:
        print("::error::GITHUB_EVENT_PATH is not set.")
        return 1
    try:
        event = json.loads(Path(event_path).read_text(encoding="utf-8"))
        pull_request = event.get("pull_request") or {}
        process_pull_request_event(
            action=event.get("action", ""),
            merged=bool(pull_request.get("merged", False)),
            pull_request_number=int(pull_request.get("number", 0)),
            title=pull_request.get("title", ""),
            body=pull_request.get("body") or "",
            projects_token=os.environ.get("PROJECTS_TOKEN", ""),
            github_token=os.environ.get("GITHUB_TOKEN", ""),
        )
    except (OSError, json.JSONDecodeError, LifecycleError) as error:
        print(f"::error::{error}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
