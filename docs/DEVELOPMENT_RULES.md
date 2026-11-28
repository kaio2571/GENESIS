# GENESIS — Development Rules

## 1. Development sequence

Work directly on `main` by default.

Use this sequence:

1. Analyze the current implementation.
2. Define scope and acceptance criteria.
3. Inspect affected files and existing changes.
4. Implement one coherent change.
5. Run targeted tests.
6. Run relevant regression tests.
7. Review the complete diff.
8. Update documentation.
9. Commit the validated result.
10. Proceed to the next task.

Use temporary branches only when technically justified.

## 2. Protect existing work

- Inspect Git status before modifying files.
- Never overwrite unreviewed changes.
- Create recoverable backups before risky or destructive operations.
- Do not commit unrelated files.
- Do not claim local tests were executed unless their output confirms it.
- Do not treat editor startup or script scanning as a substitute for tests.

## 3. Validation

Every implementation must have explicit acceptance criteria.

Use the smallest relevant test suite first, followed by regression tests.

For procedural generation, preserve reference configurations and compare:
- Output counts.
- Geometry.
- Deterministic placement.
- Relevant fingerprints or stronger canonical comparisons.

A matching fingerprint is evidence, not a universal proof of equivalence.

## 4. Scope control

- Implement one task at a time.
- Do not reopen validated work without a reproducible defect,
  failed validation, or essential unmet requirement.
- Limit correction cycles to two before reassessing the technical approach.
- Keep nonessential ideas in the backlog.
- Do not begin the next phase before the current deliverable is validated
  and documented.

## 5. Technical integrity

- Preserve existing behavior unless a change is explicitly required.
- Distinguish implemented capabilities from planned capabilities.
- Validate assumptions before expanding supported configurations.
- Document known limitations and compatibility constraints.
- Prefer explicit interfaces and reproducible tests over duplicated logic.

## 6. Documentation

Update the relevant records when architecture or behavior changes:

- `docs/DECISIONS.md`: accepted architectural decisions and rationale.
- `CHANGELOG.md`: user-visible and technical changes.
- `docs/DEVELOPMENT_RULES.md`: development and validation process.

## 7. Phase transitions

At each phase transition:
- Consolidate implementation status.
- Record completed tests and evidence.
- Record limitations and deferred work.
- Define the next phase's scope and acceptance criteria.

A phase is not complete merely because code exists; its acceptance criteria
must be validated and its work consolidated.

## Pipeline de Execução Contínua (PEC)

**Status: obrigatório para todas as etapas de desenvolvimento.**

O desenvolvimento deve ser conduzido por um único pipeline orquestrado, reduzindo comandos manuais, fragmentação de tarefas e ciclos desnecessários de interação.

### Fluxo obrigatório

1. **Inspeção:** verificar estado Git, arquivos, dependências, alterações existentes e critérios de aceitação.
2. **Planejamento:** definir escopo, operações, testes e condições de interrupção.
3. **Implementação:** executar as alterações previstas de forma controlada.
4. **Validação:** executar todas as verificações pertinentes à entrega.
5. **Correção:** corrigir falhas conhecidas e seguras, respeitando o limite de duas rodadas de correção.
6. **Avanço:** se todos os critérios forem aprovados, executar automaticamente a próxima etapa prevista no mesmo pipeline.
7. **Consolidação:** atualizar documentação e apresentar relatório final.

### Execução e apresentação dos resultados

- Preferir um único bloco orquestrador por entrega, em vez de vários blocos manuais fragmentados.
- Encadear automaticamente as etapas independentes e previamente definidas.
- Não solicitar intervenção do usuário entre etapas que possam ser executadas com segurança.
- Capturar a saída dos testes e apresentar somente falhas, avisos relevantes e informações necessárias ao diagnóstico.
- Não imprimir individualmente cada aprovação de teste.
- Preservar os logs completos quando forem necessários para auditoria ou reprodução.
- Ao final, apresentar totais de testes aprovados, falhas, avisos, etapas concluídas e etapas pendentes.
- Diferenciar claramente testes executados, testes ignorados e verificações não realizadas.
- Nunca declarar aprovação quando uma verificação obrigatória não foi executada.

### Critérios de interrupção

O pipeline deve parar quando ocorrer:

- Falha em critério obrigatório de aceitação.
- Erro desconhecido ou de impacto arquitetural.
- Alteração inesperada em arquivos ou estado Git.
- Dependência indisponível que impeça uma validação necessária.
- Risco de perda ou sobrescrita de trabalho existente.

Correções automáticas são permitidas somente quando a causa é compreendida, a solução é delimitada e os efeitos podem ser validados. Máximo de duas rodadas de correção por entrega; depois disso, interromper e apresentar diagnóstico.

### Integridade e autorização

- Nunca ocultar, ignorar ou converter erros em aprovações.
- Não sobrescrever alterações preexistentes sem inspeção e proteção.
- Não executar operações destrutivas sem justificativa e proteção recuperável.
- Não realizar commit, push ou publicação automaticamente sem autorização explícita.
- Não avançar para uma fase seguinte quando os critérios da fase atual não estiverem satisfeitos.
- Não reabrir etapas aprovadas sem defeito reproduzível, falha de validação ou requisito essencial não cumprido.

### Relatório final obrigatório

O relatório deve conter, no mínimo:

- Resultado geral: SUCCESS ou FAILED.
- Testes aprovados e reprovados.
- Avisos relevantes.
- Etapas concluídas e pendentes.
- Arquivos modificados.
- Estado Git.
- Próxima etapa autorizada ou motivo da interrupção.

**Princípio:** automatizar a sequência, não automatizar cegamente as decisões. O pipeline deve reduzir trabalho manual sem comprometer rastreabilidade, integridade ou rigor técnico.
