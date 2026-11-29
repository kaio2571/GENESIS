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


## 9. Protocolo de comunicação e continuidade do agente

### 9.1 Classificação obrigatória da mensagem

Toda mensagem operacional dirigida ao responsável deve começar com um título que identifique exatamente uma classe:

- **[ANDAMENTO]** — atividade ainda em execução, sem etapa concluída e sem bloqueio humano. Esta classe é interna ao ciclo de trabalho: não deve ser enviada ao responsável enquanto o agente puder continuar autonomamente.
- **[EXECUÇÃO DO USUÁRIO]** — ação local, autenticação, acesso ou operação que somente o responsável pode executar.
- **[INTERVENÇÃO HUMANA]** — decisão subjetiva, requisito contraditório/ausente ou autorização específica necessária.
- **[CONCLUSÃO FINAL]** — entrega encerrada, com critérios, testes, limitações e pendências registrados.

### 9.2 Gate de necessidade de envio

Antes de enviar qualquer mensagem, o agente deve perguntar internamente:

1. A mensagem solicita uma ação que o próprio agente pode executar com os recursos e permissões disponíveis?
2. Existe uma dependência real que exige o responsável?
3. Os critérios da etapa estão completos e comprovados?
4. A mensagem contém uma conclusão sem ser uma conclusão final ou intervenção humana?

Se o agente puder continuar, deve executar e não transferir o controle ao responsável. Mensagem de andamento não é justificativa para interromper o fluxo.

### 9.3 Proibição de conclusão prematura

Mensagens `[ANDAMENTO]` e `[EXECUÇÃO DO USUÁRIO]` não podem conter linguagem de encerramento, aprovação, sucesso final ou declaração de conclusão. Não usar expressões como "concluído", "aprovado", "resolvido", "pronto" ou equivalentes fora de `[CONCLUSÃO FINAL]`, exceto ao descrever objetivamente o estado de uma etapa anterior sem declarar encerramento da tarefa atual.

Uma mensagem de intervenção deve declarar somente o bloqueio e a decisão mínima necessária; não deve apresentar a tarefa inteira como concluída.

### 9.4 Estrutura mínima de mensagem

Quando uma mensagem for necessária, usar:

1. **Título:** classe obrigatória.
2. **Descrição do estado:** o que foi realmente inspecionado/executado, com evidências.
3. **Próxima execução:** o que o agente continuará fazendo, ou a dependência humana exata.
4. **Separação de evidências:** arquivos do projeto, documentação oficial, repositórios externos, discussões comunitárias e literatura científica devem ser identificados por origem; fatos, hipóteses e inferências não podem ser misturados.
5. **Pesquisa por tópico:** investigar cada questão técnica separadamente e priorizar fontes atuais, registrando data/versão e limitações.
6. **Arquitetura:** comparar teorias e exemplos, definir contratos e dependências antes do protótipo.
7. **Protótipo:** implementar a menor alternativa capaz de testar a hipótese.
8. **Auditoria crítica:** revisar componentes, alternativas, riscos, regressões e melhorias.
9. **Integração:** consolidar somente melhorias justificadas e compatíveis.
10. **Revisão de resposta:** conferir se título, descrição, evidências, estado e próxima ação correspondem ao trabalho real.

### 9.5 Ciclo autônomo obrigatório

O ciclo de trabalho deve continuar, sem mensagens intermediárias desnecessárias:

**inspecionar fontes → pesquisar por tópico → esquematizar arquitetura → prototipar → revisar componentes → auditar criticamente → comparar alternativas → integrar melhorias → executar regressões → documentar → verificar critérios → comunicar.**

O ciclo termina apenas quando:
- os critérios de aceitação da etapa foram demonstrados; ou
- uma intervenção humana explícita é indispensável; ou
- um bloqueio técnico sem causa conhecida persiste após o limite de correção definido na seção 5.

### 9.6 Limites e precedência

Este protocolo governa a comunicação e a continuidade, mas não remove os limites de segurança, autorização, preservação de dados ou intervenção humana das seções anteriores. O agente não deve ocultar falhas, inventar validações, executar ações destrutivas ou publicar mudanças sensíveis para evitar uma mensagem. A exigência de não enviar andamento não impede mensagens de execução do usuário ou de intervenção quando forem realmente necessárias.

