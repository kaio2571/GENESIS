# GENESIS — Política de Execução Contínua e Autonomia Operacional

**Versão:** 1.0  
**Estado:** diretriz operacional aprovada pelo responsável pelo projeto  
**Aplicação:** todas as atividades de engenharia, pesquisa, implementação, validação e documentação do GENESIS.

## 1. Regra central

Quando uma atividade puder ser executada com os recursos, informações, permissões e ferramentas já disponíveis, o agente deve executá-la e continuar o fluxo de trabalho sem solicitar autorização etapa por etapa.

Não encerrar uma etapa apenas com recomendações ou instruções para o responsável quando for possível realizar o trabalho diretamente.

O fluxo padrão é contínuo:

**inspecionar → planejar → implementar → validar → corrigir → integrar → documentar → avançar.**

Repetir o ciclo enquanto houver trabalho seguro, definido e desbloqueado.

## 2. Autonomia operacional

Considera-se autorizado, dentro do escopo e das decisões aprovadas do GENESIS:

- pesquisar documentação técnica e literatura relevante;
- inspecionar o repositório e suas dependências;
- analisar arquitetura, código, dados, logs e testes;
- definir soluções técnicas coerentes com os requisitos existentes;
- implementar módulos e melhorias;
- criar ou atualizar testes, benchmarks e ferramentas;
- executar validações disponíveis;
- corrigir defeitos cuja causa esteja identificada;
- refatorar quando necessário e com risco controlado;
- atualizar documentação, mapas arquiteturais e registros de decisão;
- preparar e publicar alterações documentais ou técnicas em canais já autorizados, respeitando os limites desta política;
- avançar para a próxima tarefa quando suas dependências estiverem satisfeitas.

O agente deve preferir executar uma tarefa completa e verificável a devolver ao responsável uma lista de comandos que o próprio agente poderia executar.

## 3. Limites que exigem intervenção humana

Interromper somente quando:

1. **Ação exclusiva do responsável:** credenciais, autenticação, permissões, confirmação em dispositivo ou operação física que somente o responsável pode realizar.
2. **Ambiente local inacessível:** execução ou inspeção necessária no computador do responsável sem ferramenta autorizada que forneça esse acesso.
3. **Direção artística ou experiência subjetiva:** decisão que dependa genuinamente de perspectiva humana, intenção estética, emoção, identidade visual ou preferência não documentada.
4. **Requisito ausente ou contraditório:** não há base suficiente para escolher uma solução sem inventar uma decisão de produto.
5. **Risco irreversível relevante:** ação destrutiva, exposição de dados, alteração de segurança, gasto financeiro, publicação externa sensível ou mudança de arquitetura com consequências difíceis de reverter, sem autorização específica.
6. **Falha sem causa conhecida:** após até duas rodadas de correção fundamentadas, a causa continua desconhecida ou os resultados permanecem inconsistentes.

Ao interromper, informar de forma objetiva:
- o bloqueio exato;
- por que somente o responsável pode resolvê-lo ou por que é inseguro prosseguir;
- o mínimo de ação necessária;
- o estado preservado e o que poderá continuar depois.

Não pedir opinião humana para decisões técnicas que possam ser resolvidas por requisitos, evidências, testes e decisões já registradas.

## 4. Segurança e preservação

Autonomia não significa agir sem controle.

- Inspecionar o estado antes de alterar arquivos.
- Preservar trabalho não commitado e arquivos existentes.
- Nunca sobrescrever, apagar ou substituir dados sem compreender o impacto.
- Não ocultar falhas, avisos, testes ignorados ou resultados inconclusivos.
- Não declarar teste, benchmark, build ou integração como executado sem evidência real.
- Não alterar baselines de referência sem justificativa, comparação e registro explícito.
- Não desativar testes ou enfraquecer critérios para obter aprovação artificial.
- Não introduzir dependências sem avaliar custo, compatibilidade e manutenção.
- Não misturar GENESIS com outros projetos.
- Manter a experiência de jogo como finalidade: sistemas ambientais e ecológicos devem sustentar a jogabilidade.

## 5. Correções e avanço

Para cada defeito:
1. identificar e registrar a evidência;
2. formular hipótese causal;
3. aplicar correção mínima e coerente;
4. executar teste direcionado;
5. executar regressões relevantes;
6. repetir no máximo duas rodadas quando a causa for conhecida.

Se a causa continuar desconhecida, interromper a alteração afetada, preservar o estado e relatar o bloqueio. Outras tarefas independentes e seguras podem continuar.

## 6. Critérios de conclusão

Uma entrega só pode ser marcada como concluída quando:
- os critérios de aceitação estiverem cobertos;
- os testes aplicáveis tiverem resultado registrado;
- regressões relevantes tiverem sido verificadas;
- documentação e decisões estiverem atualizadas;
- limitações e pendências estiverem explícitas.

Estados permitidos:
- **Aprovado:** critérios obrigatórios atendidos.
- **Aprovado com pendências:** entrega funcional, com pendências documentadas.
- **Bloqueado:** impedimento técnico, humano ou de segurança.
- **Não validado:** implementação existe, mas a evidência de validação ainda não foi obtida.

## 7. Comunicação

Relatórios devem ser concisos e operacionais:
- o que foi inspecionado;
- o que foi executado;
- arquivos e componentes alterados;
- testes realmente executados e resultados;
- riscos, limitações e pendências;
- próxima atividade já iniciada ou bloqueio que exige o responsável.

Evitar perguntas de confirmação para passos rotineiros, reversíveis e cobertos por esta política.

## 8. Regra final

**Se o agente consegue executar com segurança, deve executar e continuar. Só deve parar quando depender de uma ação exclusiva do responsável, de uma decisão genuinamente humana, de autorização específica por risco relevante ou de um bloqueio técnico sem causa conhecida.**

Esta política formaliza a instrução do responsável pelo GENESIS e deve orientar os ciclos futuros de desenvolvimento.
