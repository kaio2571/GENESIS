# GENESIS — Diretrizes de Arquitetura, Algoritmos e Otimização de Entregas

**Documento:** `GENESIS_ARCHITECTURE_OPTIMIZATION.md`  
**Escopo:** arquitetura de software, algoritmos, desenvolvimento de jogos, simulação ecológica e processo de engenharia.  
**Versão:** 1.0  
**Estado:** proposta consolidada para revisão e adoção.

## 1. Propósito

Este documento traduz descobertas de pesquisa sobre arquitetura de algoritmos e desenvolvimento de jogos em diretrizes aplicáveis ao GENESIS.

O objetivo é acelerar e tornar previsíveis as entregas sem reduzir requisitos funcionais, precisão matemática e coerência ecológica, qualidade visual e jogabilidade, cobertura de testes, rastreabilidade ou capacidade de evolução.

**Princípio central:** otimizar significa alcançar o mesmo ou melhor resultado com menos desperdício, nunca entregar menos.

As técnicas descritas são propostas; não se declara que já estejam implementadas.

## 2. Contexto do projeto

GENESIS é um jogo de exploração, investigação e restauração ecológica. A simulação ambiental e biológica deve sustentar a experiência de jogo; o projeto não deve se transformar em um simulador científico sem objetivos de jogabilidade.

Ambiente de desenvolvimento: Godot 4.7.2, GDScript, com possibilidade de extensões nativas quando medições demonstrarem benefício.

Fundação existente:
- `GenesisSpatial`: convenções espaciais, dimensões, indexação e espaçamento.
- `GenesisUnits`: unidades e convenções temporais.
- `GenesisSeed`: sementes determinísticas por domínio.
- `GenesisTerrain`: análise de elevação, gradientes, declividade, orientação e normais.
- `WorldGenerator`: geração procedural de terreno, hidrologia, rios e vegetação inicial.

A Fase 2 — Geografia — está em andamento. A análise de `GenesisTerrain` foi integrada ao processo de geração e à filtragem de declividade na distribuição de árvores. Uma execução controlada anteriormente registrada totalizou 167 testes aprovados, zero falhas e zero avisos. Esse resultado é histórico, não uma garantia para versões futuras. A próxima entrega prevista é `GenesisEnvironment v0.1`, na Fase 3.

## 3. Evidências acadêmicas e implicações

### 3.1 Arquitetura de mecânicas e reutilização

Mizutani, Daros e Kon (2021), em revisão sistemática de arquitetura de mecânicas digitais de jogos, analisaram 36 estudos. ECS e abordagens orientadas a dados aparecem como opções relevantes para organizar mecânicas e favorecer reutilização.

**Implicação:** separar estado, dados, regras e apresentação quando isso reduzir acoplamento e permitir reutilização entre espécies e sistemas. Não converter automaticamente todos os objetos para ECS.

Referência: *Software Architecture for Digital Game Mechanics: A Systematic Literature Review*. Entertainment Computing, 38, 100421.

### 3.2 Data-Oriented Design e multithreading

Estudos comparativos de OOP e Data-Oriented Design (DOD) relatam ganhos em cargas específicas, sobretudo com processamento em lote e acesso contíguo aos dados. Um estudo de 2022 relata aceleração de até 13,25 vezes em determinados trechos de benchmark. Esse valor não é previsão geral para GENESIS.

Um estudo comparativo de 2026 envolvendo Unity e Godot 4 relata até 37,3 vezes em benchmark específico de movimentação em massa com implementação Godot baseada em GDExtension/C++. O resultado envolve execução nativa e diferenças de implementação; não deve ser atribuído exclusivamente ao DOD.

**Implicações:**
- GDScript para orquestração, regras de alto nível, integração com Godot e ferramentas.
- DOD para populações numerosas e dados atualizados em lote, quando profiling justificar.
- C++/GDExtension somente após identificação de gargalo real.
- Comparar alternativas equivalentes com os mesmos requisitos e cargas.

### 3.3 ECS: escolha dependente do padrão de acesso

Estudos comparativos de sparse-set e archetype-based apontam compromissos:
- sparse-set tende a favorecer alterações frequentes na composição das entidades;
- archetypes tendem a favorecer iteração em lote sobre entidades com composição semelhante, podendo encarecer alterações estruturais.

**Implicação:** escolher a estrutura conforme o padrão de cada subsistema. Uma arquitetura híbrida pode ser melhor que impor ECS universal. Grades e campos numéricos não precisam ser entidades ECS.

### 3.4 Modelos arquiteturais e compreensão

A pesquisa SyDRA (2025) investigou recuperação e visualização da arquitetura de engines. O estudo com desenvolvedores relata benefícios de modelos arquiteturais para compreender dependências e analisar impactos.

**Implicação:** manter mapas de módulos, contratos e relações entre produtores e consumidores de dados.

### 3.5 Dependências e regressão

Estudos de desenvolvimento industrial de jogos mostram que alterações em um artefato podem afetar dependências transitivas. Pesquisas sobre regressão em jogos exploram gravação/reprodução e testes específicos.

**Implicação:** uma alteração deve disparar testes do módulo e de seus consumidores afetados. Testes seletivos aceleram ciclos locais, mas não substituem a suíte completa nos marcos de integração e encerramento.

### 3.6 Planejamento iterativo e feedback

Estudos de campo em projetos de jogos apontam associação positiva entre planejamento, feedback iterativo e qualidade.

**Implicação:** cada entrega precisa de validação técnica e avaliação da experiência jogável. Correção técnica não garante, por si só, boa jogabilidade.

### 3.7 Simulação adaptativa

Pesquisas sobre dispersão populacional com refinamento adaptativo de malha relatam redução de custo computacional em cenários específicos, mantendo métricas espaciais dentro de tolerâncias do estudo.

**Implicação:** investigar resolução variável perto do jogador, em regiões com mudanças ecológicas relevantes e em regiões distantes mais estáveis. Agregação só é aceitável se preservar variáveis e invariantes relevantes. Cada mecanismo precisa de validação própria.

### 3.8 Geração procedural combinada

Revisões de geração procedural identificam métodos construtivos, ruído, busca/otimização e aprendizado de máquina.

**Implicação:** combinar métodos conforme a função:
1. geração construtiva para estruturas geográficas;
2. modelos matemáticos para condições físicas e ambientais;
3. regras ecológicas para distribuição e dinâmica dos organismos;
4. busca/otimização quando houver critérios mensuráveis;
5. validação para rejeitar resultados inadequados.

A geração não deve depender exclusivamente de ruído aleatório.

## 4. Arquitetura recomendada

As cinco camadas abaixo são fronteiras lógicas de responsabilidade, não exigem projetos ou executáveis separados.

### Camada 1 — Gameplay e apresentação
Interação do jogador, interface, câmera, representação visual, áudio, feedback e integração com o jogo. Prioridade: Godot e GDScript.

### Camada 2 — Sistemas ecológicos
Biomas, organismos, populações, crescimento, mortalidade, interações, evolução, adaptação e comportamento. Consumir contratos espaciais e ambientais estáveis, sem duplicar cálculos da fundação.

### Camada 3 — Computação e algoritmos
DOD, processamento em lote, ECS seletivo, paralelismo, algoritmos de alto custo e extensões nativas justificadas por benchmark.

### Camada 4 — Infraestrutura de simulação
Relógio ecológico, campos espaciais, eventos, recursos, persistência, observabilidade e níveis de resolução. O delta de renderização não é relógio ecológico autoritativo.

### Camada 5 — Fundação matemática
Unidades, geometria, determinismo, convenções espaciais, modelos físicos, invariantes e validação. Relacionada a `GenesisSpatial`, `GenesisUnits`, `GenesisSeed` e `GenesisTerrain`.

### Preocupações transversais
Testes, documentação, profiling, métricas, rastreabilidade, compatibilidade de contratos e regressão devem atravessar todas as camadas.

## 5. Diretrizes arquiteturais

### 5.1 Contratos antes da implementação

Antes de implementar um módulo, definir:
- responsabilidade e limites;
- entradas e saídas;
- tipos e unidades;
- dimensões e indexação;
- invariantes e tratamento de dados inválidos;
- determinismo esperado;
- consumidores e dependências;
- critérios de aceitação;
- custo computacional esperado, quando relevante.

### 5.2 DOD seletivo

Usar DOD quando muitos elementos compartilham operações, dados são processados em lote, acesso contíguo melhora localidade de cache e medições mostram custo relevante de alocações, chamadas ou indireção. Não adotar por tendência; clareza e manutenção também contam.

### 5.3 ECS seletivo ou híbrido

Avaliar frequência de mudança de componentes, frequência de iteração, população, padrão de consulta, sincronização e complexidade. Escolher sparse-set, archetypes ou outra estrutura conforme o subsistema.

### 5.4 Paralelismo controlado

Paralelizar tarefas independentes após definir propriedade dos dados, dependências, condições de corrida, sincronização, determinismo, transferência e memória. Paralelismo não é automaticamente mais rápido em tarefas pequenas.

### 5.5 GDExtension/C++ baseada em evidência

1. Executar profiling.
2. Registrar baseline.
3. Criar benchmark representativo.
4. Implementar alternativa nativa isolada.
5. Verificar equivalência funcional.
6. Comparar tempo, memória e custo de integração.
7. Manter a alternativa mais simples que cumpra os requisitos.

### 5.6 Simulação adaptativa

A resolução pode variar por distância, relevância ecológica ou atividade se:
- estados agregados tiverem semântica definida;
- transições preservarem invariantes relevantes;
- recursos não forem criados ou destruídos artificialmente;
- erros forem medidos;
- transições forem reproduzíveis e testáveis.

Não presumir que todos os mecanismos biológicos podem ser agregados da mesma maneira.

### 5.7 Geração procedural híbrida

Separar geração de estruturas, avaliação de qualidade, simulação física, distribuição ecológica e validação. Sementes e domínios independentes devem continuar permitindo reprodução controlada.

## 6. Infraestrutura de desenvolvimento proposta — GDI

**Genesis Development Infrastructure (GDI)** é uma infraestrutura de engenharia para apoiar o desenvolvimento, não um sistema de gameplay.

| Componente | Responsabilidade | Prioridade |
|---|---|---|
| Dependency Analyzer | Identificar dependências e impactos | Alta |
| Contract Validator | Validar contratos entre módulos | Alta |
| Test Orchestrator | Executar testes relevantes e regressões | Alta |
| Benchmark Registry | Registrar resultados por versão | Alta |
| Architecture Mapper | Gerar mapas arquiteturais | Média |
| Decision Ledger | Preservar decisões e justificativas | Alta |
| Build Cache | Evitar reconstruções redundantes com segurança | Condicional |
| Delivery Tracker | Acompanhar critérios, pendências e estado | Média |

Construir a GDI incrementalmente. Não interromper o desenvolvimento do jogo para criar antecipadamente uma plataforma completa.

### Segurança da automação
- Não sobrescrever alterações locais sem inspeção.
- Não apagar artefatos ou baselines sem autorização.
- Não persistir baselines automaticamente sem aprovação explícita.
- Não esconder falhas ou avisos.
- Não tratar testes ignorados como aprovados.
- Não reutilizar cache sem validar dependências e entradas.
- Não executar ações destrutivas, commits ou publicação sem autorização explícita.

## 7. Processo de entrega otimizado — PEC-X

### Etapa 1 — Inspeção
Verificar estado do repositório, alterações locais, arquivos, contratos, dependências, testes e baselines.

### Etapa 2 — Especificação
Definir problema, escopo, requisitos, contratos, critérios de aceitação, riscos e plano de validação.

### Etapa 3 — Planejamento paralelo e integração sequencial
Dividir a análise em frentes independentes: modelagem matemática, arquitetura/contratos, desenho de testes, pesquisa e documentação. Essas atividades podem avançar em paralelo quando não houver dependências conflitantes. A implementação no repositório segue o fluxo oficial Main First: uma unidade de código por vez, integrada e validada na branch principal antes da próxima. Não executar alterações concorrentes sobre os mesmos arquivos. Implementações dependentes de decisões matemáticas aguardam sua estabilização.

### Etapa 4 — Implementação incremental
Mudanças pequenas e rastreáveis, compatibilidade preservada, testes criados junto com o código e sem misturar refatorações não relacionadas.

### Etapa 5 — Validação local
Testes unitários, propriedades, casos extremos, dados inválidos, determinismo, formatação e análise estática.

### Etapa 6 — Validação sistêmica
Integração, regressões dos consumidores, métricas/fingerprints, inicialização do projeto e validação visual/jogável quando aplicável.

### Etapa 7 — Profiling e otimização
Identificar gargalo, registrar baseline, testar hipótese, comparar alternativas e manter a mudança somente se houver benefício demonstrado sem perda de requisitos.

### Etapa 8 — Consolidação
Documentar decisões, resultados reais, pendências, dívida técnica e critérios de encerramento.

### Estados de entrega
- **Aprovado:** critérios obrigatórios cumpridos.
- **Aprovado com pendências:** núcleo validado, mas itens documentados impedem encerramento total.
- **Bloqueado:** falha relevante, inconsistência ou causa desconhecida; não avançar sobre base instável.

## 8. Métricas de eficiência

Medir eficiência de engenharia e eficiência de execução separadamente.

| Indicador | Definição |
|---|---|
| Lead time | Tempo entre especificação aprovada e entrega validada |
| Retrabalho | Esforço para corrigir incompatibilidades ou decisões evitáveis |
| Taxa de regressão | Defeitos introduzidos por mudanças |
| Cobertura de requisitos | Requisitos com evidência de implementação e validação |
| Custo de integração | Tempo/esforço para integrar módulos |
| Tempo de validação | Duração dos testes por nível |
| CPU/GPU/RAM | Consumo em cargas representativas |
| Alocações | Volume e frequência de alocações |
| Reutilização | Uso efetivo de componentes compartilhados |
| Erro de aproximação | Diferença entre simulação agregada e referência detalhada |

Não otimizar lead time isoladamente: uma entrega mais rápida que aumenta regressões pode elevar o custo total.

## 9. Aplicação ao roadmap

### Fase 2 — Geografia (em andamento)
- Consolidar `GenesisTerrain` e `WorldGenerator`.
- Manter testes de terreno, hidrologia e geração.
- Verificar consistência entre superfície final entalhada e dados usados em análises posteriores.
- Documentar limitações atuais da grade e do modelo hidrológico.
- Não reabrir módulos aprovados sem defeito demonstrado ou requisito essencial ausente.

### Fase 3 — Ambiente
Próxima entrega: `GenesisEnvironment v0.1`.

Antes da implementação:
- inspecionar `SCALE_STANDARD_v1.md` e `DECISIONS.md`;
- definir contratos, unidades e parâmetros;
- distinguir condições de entrada de estados ambientais simulados;
- não chamar índice heurístico de umidade real;
- testar determinismo, limites, dimensões e valores não finitos.

A integração deve ser aditiva e preservar resultados históricos de terreno, rios e vegetação, salvo mudança deliberada e aprovada.

### Fase 4 — Vida vegetal
Catálogo e perfis de espécies, estados fisiológicos, crescimento, competição, mortalidade, dados em lote quando justificados e validação das respostas ambientais.

### Fase 5 — Ecossistemas
Animais, relações tróficas, decomposição, ciclos de nutrientes e dinâmica populacional.

### Fases 6 e 7 — Evolução e comportamento
Hereditariedade, variabilidade, seleção, sucesso reprodutivo, comportamento emergente e validação.

### Fases 8 e 9 — Jogo, escala e otimização
Ferramentas e objetivos do Guardião Ecológico, exploração, restauração, streaming, persistência, LOD visual/ecológico, paralelismo e profiling.

## 10. Plano de adoção

| Momento | Adoção |
|---|---|
| Imediato | Contratos, dependências, regressão e métricas |
| Fases 3–4 | Estruturas compartilhadas e validação ambiental/biológica |
| Fases 4–5 | Benchmarks DOD, ECS e paralelismo |
| Fases 6–7 | Simulação adaptativa e resolução variável |
| Fases 8–9 | Streaming, persistência e otimização de escala |

## 11. Critérios para aceitar uma otimização

Uma otimização só será incorporada quando:
1. existir problema ou custo mensurável;
2. houver hipótese técnica explícita;
3. a alternativa for comparada com baseline;
4. os resultados forem reproduzíveis;
5. requisitos funcionais continuarem atendidos;
6. erros numéricos/aproximações estiverem em tolerâncias justificadas;
7. testes de regressão passarem;
8. custo de manutenção e integração for aceitável;
9. resultados e limitações forem documentados.

Sem benefício comprovado, manter a solução mais simples.

## 12. Limitações e riscos

- Benchmarks acadêmicos não são transferíveis automaticamente para GENESIS.
- Ganhos de C++/GDExtension dependem de carga, implementação, hardware e integração.
- ECS não é necessariamente adequado para grades, campos e todos os dados.
- Agregação ecológica pode alterar dinâmica populacional se não preservar mecanismos relevantes.
- Paralelismo pode introduzir condições de corrida e dificultar determinismo.
- Testes seletivos podem omitir regressões se o grafo de dependências estiver incompleto.
- A infraestrutura de engenharia não deve consumir recursos desproporcionais ao desenvolvimento do jogo.

## 13. Referências acadêmicas verificadas

Os metadados bibliográficos abaixo foram conferidos em páginas de editoras, anais, repositórios institucionais ou registros DOI. Os resultados quantitativos citados no texto pertencem aos experimentos originais e não constituem previsões de desempenho para GENESIS.

1. **Mizutani, W. K.; Daros, V. K.; Kon, F. (2021).** *Software Architecture for Digital Game Mechanics: A Systematic Literature Review*. Entertainment Computing, 38, 100421. [https://doi.org/10.1016/j.entcom.2021.100421](https://doi.org/10.1016/j.entcom.2021.100421).

2. **Wingqvist, D.; Wickström, F.; Memeti, S. (2022).** *Evaluating the performance of object-oriented and data-oriented design with multi-threading in game development*. 2022 IEEE Games, Entertainment, Media Conference (GEM), pp. 1–6. [https://doi.org/10.1109/GEM56474.2022.10017610](https://doi.org/10.1109/GEM56474.2022.10017610).

3. **Cox, L.; Williams, B.; Vickers, J.; Ward, D.; Headleand, C. (2025).** *Run-time Performance Comparison of Sparse-set and Archetype Entity-Component Systems*. Computer Graphics and Visual Computing (CGVC 2025), The Eurographics Association. [https://doi.org/10.2312/cgvc.20251224](https://doi.org/10.2312/cgvc.20251224).

4. **Ullmann, G. C.; Guéhéneuc, Y.-G.; Petrillo, F.; Anquetil, N.; Politowski, C. (2025).** *SyDRA: An approach to understand game engine architecture*. Entertainment Computing, 52, 100832. [https://doi.org/10.1016/j.entcom.2024.100832](https://doi.org/10.1016/j.entcom.2024.100832).

5. **Ostrowski, M.; Aroudj, S. (2013).** *Automated Regression Testing within Video Game Development*. GSTF Journal on Computing, 3, article 10. [https://doi.org/10.7603/s40601-013-0010-4](https://doi.org/10.7603/s40601-013-0010-4).

6. **Liu, J.-W.; Ho, C.-Y.; Chang, J. Y. T.; Tsai, J. C. A. (2019).** *The role of Sprint planning and feedback in game development projects: Implications for game quality*. Journal of Systems and Software, 154, 79–91. [https://doi.org/10.1016/j.jss.2019.04.057](https://doi.org/10.1016/j.jss.2019.04.057).

7. **Gilbert, M. A.; White, S. M.; Bullock, J. M.; Gaffney, E. A. (2017).** *Speeding up the simulation of population spread models*. Methods in Ecology and Evolution, 8(4), 501–510. [https://doi.org/10.1111/2041-210X.12684](https://doi.org/10.1111/2041-210X.12684).

8. **Farrokhi Maleki, M.; Zhao, R. (2024).** *Procedural Content Generation in Games: A Survey with Insights on Emerging LLM Integration*. Proceedings of the Twentieth AAAI Conference on Artificial Intelligence and Interactive Digital Entertainment (AIIDE 2024), 20(1), 167–178. [https://doi.org/10.1609/aiide.v20i1.31877](https://doi.org/10.1609/aiide.v20i1.31877).

9. **Erdweg, S.; Lichter, M.; Weiel, M. (2015).** *A Sound and Optimal Incremental Build System with Dynamic Dependencies*. Proceedings of the 2015 ACM SIGPLAN International Conference on Object-Oriented Programming, Systems, Languages, and Applications (OOPSLA), pp. 89–106. [https://doi.org/10.1145/2814270.2814316](https://doi.org/10.1145/2814270.2814316).

10. **Autores não confirmados nos metadados consultados (2026).** *Comparative Analysis of Data-Oriented Design Performance in Game Engines: A Case Study of Unity and Godot*. 2026 11th International Conference on Computer Science and Engineering (UBMK). DOI informado pela IEEE: [https://doi.org/10.1109/UBMK71847.2026.11745143](https://doi.org/10.1109/UBMK71847.2026.11745143). A lista de autores deve ser completada quando o registro bibliográfico integral estiver disponível.

**Nota de integridade bibliográfica:** as referências 1–9 possuem autoria, veículo e DOI identificados nas fontes consultadas. Para a referência 10, não inferimos nomes ausentes. Antes de reutilizar os resultados em publicação acadêmica externa, conferir a versão final do artigo, eventuais correções e os metadados completos da IEEE.
  
## 14. Decisões propostas para aprovação

- [ ] Adotar PEC-X como processo de entrega.
- [ ] Adotar contratos explícitos antes da implementação.
- [ ] Adotar testes de regressão por dependência e suíte completa nos marcos.
- [ ] Adotar DOD seletivamente, mediante benchmark.
- [ ] Manter ECS como opção seletiva ou híbrida.
- [ ] Condicionar GDExtension/C++ a profiling e comparação.
- [ ] Planejar simulação adaptativa para as fases de escala.
- [ ] Construir GDI incrementalmente, sem interromper o jogo.
- [ ] Preservar a distinção entre simulação ecológica e experiência jogável.

**Estado final:** diretrizes propostas. As decisões só se tornam normativas após revisão e aprovação no registro de decisões do projeto.


## 15. Protocolo operacional do agente e comunicação

A execução autônoma e a comunicação com o responsável seguem `docs/AUTONOMOUS_EXECUTION_POLICY.md`, que é a fonte normativa detalhada.

Regras resumidas:
- Antes de enviar uma mensagem, verificar se o agente ainda consegue executar a próxima ação com recursos e permissões disponíveis. Se conseguir, continuar sem transferir o trabalho ao responsável.
- Mensagens operacionais devem usar um título de classe: `[ANDAMENTO]`, `[EXECUÇÃO DO USUÁRIO]`, `[INTERVENÇÃO HUMANA]` ou `[CONCLUSÃO FINAL]`.
- Mensagens de andamento não são enviadas enquanto o fluxo puder continuar autonomamente.
- Não declarar conclusão, aprovação ou resolução fora de uma mensagem final de encerramento. Mensagens de intervenção devem explicitar o bloqueio sem sugerir conclusão.
- Quando comunicação for necessária, apresentar evidências e separar fontes do projeto, documentação oficial, repositórios externos, discussões comunitárias e literatura científica; distinguir fatos, hipóteses e inferências.
- Pesquisar cada questão técnica por tópico, priorizando fontes atuais e registrando versões/datas relevantes.
- Definir arquitetura, contratos e critérios de aceitação antes do protótipo; revisar componentes, auditar criticamente, comparar alternativas e integrar apenas melhorias justificadas.
- Revisar a resposta final para garantir correspondência entre título, execução real, evidências, testes, pendências e próxima ação.

O protocolo não autoriza ocultar falhas, inventar validações, sobrescrever trabalho, executar ações destrutivas ou ignorar limites de segurança. A política operacional completa prevalece em caso de divergência.
