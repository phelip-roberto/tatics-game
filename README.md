# Tatics Game

Protótipo de RPG tático single-player em Godot 4, desenvolvido em GDScript para PC. O projeto começa com uma batalha tática em grid hexagonal flat-top; a arte geométrica atual é provisória.

## Requisitos

- Godot 4.7 ou compatível com a versão indicada em `project.godot`.

## Testes

Os testes de logica usam GDScript e o modo headless do Godot, sem framework ou dependencias externas. Execute na raiz do projeto:

```powershell
godot --headless --path . --script res://tests/test_runner.gd
```

O processo termina com codigo `0` quando todos os casos passam e `1` quando algum caso falha. `project.godot` declara compatibilidade com Godot 4.7; use essa versao para executar o projeto e os testes.

## Executar

1. Abra o Godot Project Manager.
2. Selecione **Import** e escolha o arquivo `project.godot` nesta pasta.
3. Abra o projeto e pressione **F6** para executar a cena atual ou **F5** para executar a cena principal.

## Estrutura

```text
assets/       Recursos visuais e de áudio
resources/    Recursos reutilizáveis do Godot
scenes/       Cenas do jogo
scripts/      Lógica GDScript
ui/           Interface
AGENTS.md     Convenções e contexto para desenvolvimento assistido
BACKLOG.md    Resumo do backlog do produto
Backlog_Tecnico_RPG_Tatico_v2_0.md  Especificação detalhada dos tickets
```

## Estado do protótipo

O projeto contém uma cena de batalha com grid hexagonal, uma unidade placeholder, seleção e movimentação direta por alcance. Pathfinding, prévia/confirmação/cancelamento de movimento, turnos e combate ainda estão por implementar. Consulte os backlogs antes de iniciar um ticket.

## Convenção de commits

As mensagens seguem [Conventional Commits](https://www.conventionalcommits.org/), no formato:

```text
<tipo>(<escopo>): <descrição no imperativo, em inglês>
```

Tipos comuns: `feat` para funcionalidade, `fix` para correção, `refactor` para mudança estrutural, `docs` para documentação, `test` para testes e `chore` para manutenção. Exemplo: `chore(repo): add project setup documentation`.

## Escopo

O jogo é single-player. Multiplayer, backend, progressão persistente e migração para 3D estão fora do escopo atual.

## GitHub PR e ciclo dos tickets

Use o número de uma issue GitHub real na seção **Related Issue** do corpo do PR:

- Use `Closes #N` quando o PR concluir o ticket por inteiro.
- Use `Refs #N` quando o PR estiver relacionado, mas não concluir o ticket.
- Use `[NO-TICKET]` no título quando nenhum ticket do backlog se aplicar.
- Título, branch, documento Markdown ou URL comum não substituem uma referência de issue.

O workflow `.github/workflows/pr-ticket-project-status.yml` reage a PRs abertos, reabertos, prontos para revisão e fechados. Ao abrir um PR com `Refs #N` ou `Closes #N`, ele move tanto o item do ticket quanto o item do PR no Project #1 para **In review**. Um merge com `Closes #N` move ambos para **Done** e fecha o ticket. PR fechado sem merge não move para **Done**; `Refs #N` nunca fecha nem conclui o ticket.

### Configuração do workflow

O `GITHUB_TOKEN` é limitado ao repositório e não consegue editar este Project v2 de usuário. Crie um Personal Access Token clássico com os scopes `project` e `repo` e salve-o em **Settings → Secrets and variables → Actions** como o secret `PROJECTS_TOKEN`. Não coloque o token no repositório. Tokens fine-grained não têm suporte para Projects pertencentes a uma conta de usuário. Consulte [automação de Projects com Actions](https://docs.github.com/en/issues/planning-and-tracking-with-projects/automating-your-project/automating-projects-using-actions) e [autenticação da API de Projects](https://docs.github.com/en/issues/planning-and-tracking-with-projects/automating-your-project/using-the-api-to-manage-projects).

O workflow limita o `GITHUB_TOKEN` a `contents: read` e `issues: write`. Ele usa `pull_request` e só roda em PRs do próprio repositório, pois PRs de forks não recebem o secret `PROJECTS_TOKEN`. O workflow faz checkout apenas de `main`; não execute nem faça checkout do código enviado pelo PR nesse workflow.

Os testes do parser e do ciclo de status usam apenas a biblioteca padrão do Python:

```powershell
python -m unittest discover -s tests -p test_pr_ticket_lifecycle.py
```
