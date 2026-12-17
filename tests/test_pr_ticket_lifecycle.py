import importlib.util
import subprocess
import sys
import unittest
from pathlib import Path
from unittest.mock import patch


SCRIPT_PATH = (
    Path(__file__).resolve().parents[1]
    / ".github"
    / "scripts"
    / "pr_ticket_lifecycle.py"
)
SPEC = importlib.util.spec_from_file_location("pr_ticket_lifecycle", SCRIPT_PATH)
LIFECYCLE = importlib.util.module_from_spec(SPEC)
assert SPEC is not None and SPEC.loader is not None
sys.modules[SPEC.name] = LIFECYCLE
SPEC.loader.exec_module(LIFECYCLE)


def make_project_response(
    status="Backlog", pr_status="Backlog", in_project=True, pr_in_project=True
):
    item = {
        "id": "issue-project-item",
        "project": {"id": "project-1"},
        "fieldValues": {
            "nodes": [
                {
                    "name": status,
                    "optionId": f"option-{status.lower().replace(' ', '-')}",
                    "field": {"id": "status-field", "name": "Status"},
                }
            ]
        },
    }
    project_items = [item] if in_project else []
    pr_item = {
        "id": "pr-project-item",
        "project": {"id": "project-1"},
        "fieldValues": {
            "nodes": [{
                "name": pr_status,
                "optionId": f"option-{pr_status.lower().replace(' ', '-')} ".strip(),
                "field": {"id": "status-field", "name": "Status"},
            }]
        },
    }
    return {
        "repository": {
            "issue": {
                "number": 4,
                "title": "RPG-004 — Criar coordenador da batalha",
                "repository": {"nameWithOwner": "phelip-roberto/tatics-game"},
                "projectItems": {"nodes": project_items},
            },
            "pullRequest": {
                "number": 12,
                "projectItems": {"nodes": [pr_item] if pr_in_project else []},
            },
        },
        "user": {
            "projectV2": {
                "id": "project-1",
                "fields": {
                    "nodes": [
                        {
                            "id": "status-field",
                            "name": "Status",
                            "options": [
                                {"id": "option-backlog", "name": "Backlog"},
                                {"id": "option-in-review", "name": "In review"},
                                {"id": "option-done", "name": "Done"},
                            ],
                        }
                    ]
                },
            }
        },
    }


class ParseReferencesTests(unittest.TestCase):
    def test_parses_closes_and_refs(self):
        refs = LIFECYCLE.parse_issue_references(
            "[RPG-004] feat(battle): coordinator",
            "## Related Issue\nCloses #4\nRefs #5",
        )
        self.assertEqual(
            [(ref.number, ref.keyword) for ref in refs],
            [(4, "closes"), (5, "refs")],
        )

    def test_ignores_no_ticket_title_and_html_comment(self):
        refs = LIFECYCLE.parse_issue_references(
            "[NO-TICKET] chore(repo): docs",
            "Closes #4\n<!-- Refs #5 -->",
        )
        self.assertEqual(refs, [])


class PullRequestLifecycleTests(unittest.TestCase):
    def run_event(self, action, merged, body, response=None, title="[RPG-004] fix"):
        graph_calls = []
        close_calls = []
        project_response = response or make_project_response()

        def fake_graphql(query, token, variables):
            graph_calls.append((query, token, variables))
            if query == LIFECYCLE.LOOKUP_QUERY:
                return project_response
            return {
                "updateProjectV2ItemFieldValue": {
                    "projectV2Item": {"id": "issue-project-item"}
                }
            }

        with (
            patch.object(LIFECYCLE, "run_graphql", side_effect=fake_graphql),
            patch.object(
                LIFECYCLE,
                "close_repository_issue",
                side_effect=lambda issue_number, token: close_calls.append(issue_number),
            ),
        ):
            LIFECYCLE.process_pull_request_event(
                action=action,
                merged=merged,
                pull_request_number=12,
                title=title,
                body=body,
                projects_token="projects-token",
                github_token="github-token",
            )
        return graph_calls, close_calls

    def test_opened_closes_moves_issue_item_to_in_review(self):
        calls, closes = self.run_event("opened", False, "Closes #4")
        self.assertEqual(len(calls), 3)
        mutation = calls[1][2]
        self.assertEqual(mutation["itemId"], "issue-project-item")
        self.assertEqual(mutation["optionId"], "option-in-review")
        self.assertEqual(calls[2][2]["itemId"], "pr-project-item")
        self.assertEqual(calls[2][2]["optionId"], "option-in-review")
        self.assertEqual(closes, [])

    def test_opened_refs_moves_issue_item_to_in_review(self):
        calls, closes = self.run_event("opened", False, "Refs #4")
        self.assertEqual(len(calls), 3)
        self.assertEqual(calls[1][2]["optionId"], "option-in-review")
        self.assertEqual(calls[2][2]["optionId"], "option-in-review")
        self.assertEqual(closes, [])

    def test_merged_closes_moves_issue_to_done_and_closes_it(self):
        calls, closes = self.run_event("closed", True, "Closes #4")
        self.assertEqual(len(calls), 3)
        self.assertEqual(calls[1][2]["optionId"], "option-done")
        self.assertEqual(calls[2][2]["optionId"], "option-done")
        self.assertEqual(closes, [4])

    def test_closed_without_merge_does_not_update_or_close(self):
        calls, closes = self.run_event("closed", False, "Closes #4")
        self.assertEqual(calls, [])
        self.assertEqual(closes, [])

    def test_merged_refs_does_not_mark_done_or_close(self):
        calls, closes = self.run_event("closed", True, "Refs #4")
        self.assertEqual(calls, [])
        self.assertEqual(closes, [])

    def test_no_ticket_pr_does_not_update_issue(self):
        calls, closes = self.run_event(
            "closed",
            True,
            "Closes #4",
            title="[NO-TICKET] chore(repo): docs",
        )
        self.assertEqual(calls, [])
        self.assertEqual(closes, [])

    def test_issue_not_in_project_is_non_fatal(self):
        response = make_project_response(in_project=False)
        calls, closes = self.run_event("opened", False, "Closes #4", response=response)
        self.assertEqual(len(calls), 2)
        self.assertEqual(closes, [])

    def test_merged_closes_still_closes_issue_missing_from_project(self):
        response = make_project_response(in_project=False)
        calls, closes = self.run_event("closed", True, "Closes #4", response=response)
        self.assertEqual(len(calls), 2)
        self.assertEqual(closes, [4])

    def test_repeated_event_does_not_write_status_twice(self):
        response = make_project_response(status="In review", pr_status="In review")
        calls, closes = self.run_event("opened", False, "Closes #4", response=response)
        self.assertEqual(len(calls), 1)
        self.assertEqual(closes, [])

    def test_opened_pr_item_moves_even_when_ticket_is_already_in_review(self):
        response = make_project_response(status="In review", pr_status="Backlog")
        calls, closes = self.run_event("opened", False, "Refs #4", response=response)
        self.assertEqual(len(calls), 2)
        self.assertEqual(calls[1][2]["itemId"], "pr-project-item")
        self.assertEqual(calls[1][2]["optionId"], "option-in-review")
        self.assertEqual(closes, [])

    def test_missing_issue_reference_is_a_noop_without_token(self):
        LIFECYCLE.process_pull_request_event(
            "opened", False, "[RPG-004] fix", "No issue reference", "", "github-token"
        )

    def test_missing_project_token_fails_clearly(self):
        with self.assertRaisesRegex(LIFECYCLE.LifecycleError, "PROJECTS_TOKEN is missing"):
            LIFECYCLE.process_pull_request_event(
                "opened", False, "[RPG-004] fix", "Closes #4", "", "github-token"
            )

    def test_invalid_project_token_fails_without_closing_issue(self):
        with (
            patch.object(
                LIFECYCLE,
                "run_graphql",
                side_effect=LIFECYCLE.LifecycleError("invalid PROJECTS_TOKEN"),
            ),
            patch.object(LIFECYCLE, "close_repository_issue") as close_issue,
            self.assertRaisesRegex(LIFECYCLE.LifecycleError, "invalid PROJECTS_TOKEN"),
        ):
            LIFECYCLE.process_pull_request_event(
                "closed",
                True,
                "[RPG-004] fix",
                "Closes #4",
                "invalid-token",
                "github-token",
            )
        close_issue.assert_not_called()

    def test_invalid_token_api_error_is_reported_without_echoing_token(self):
        token = "secret-token-value"
        failure = subprocess.CompletedProcess(
            args=["gh"],
            returncode=1,
            stdout="",
            stderr=f"HTTP 401: {token} is invalid",
        )
        with (
            patch.object(LIFECYCLE, "_run_gh", return_value=failure),
            self.assertRaisesRegex(LIFECYCLE.LifecycleError, "PROJECTS_TOKEN") as error,
        ):
            LIFECYCLE.run_graphql("query { viewer { login } }", token, {})
        self.assertNotIn(token, str(error.exception))


if __name__ == "__main__":
    unittest.main()
