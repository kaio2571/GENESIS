# GenesisEnvironment v0.1

**Status:** Implementado e validado
**Fase:** 3 — Estado ambiental inicial
**Schema:** `GENESIS_ENVIRONMENT_V0_1`

## 1. Objetivo

`GenesisEnvironment` inicializa condições ambientais derivadas da superfície
final do terreno. A versão 0.1 estabelece um contrato físico mínimo para que
os próximos sistemas ecológicos possam consumir dados ambientais consistentes.

O módulo não gera terreno, não calcula hidrologia e não simula o clima ao longo
do tempo.

## 2. Responsabilidades

Implementadas:

- Campo espacial de temperatura em Kelvin.
- Gradiente térmico vertical configurável.
- Forçamento uniforme de precipitação.
- Conversão de precipitação para metros por segundo.
- Validação de entradas e resultados físicos.
- Metadados de proveniência e identificação do schema.
- Saída determinística para entradas idênticas.

Fora do escopo desta versão:

- Umidade relativa.
- Umidade volumétrica do solo.
- Infiltração, retenção e drenagem do solo.
- Vento e circulação atmosférica.
- Radiação e exposição solar.
- Sistemas meteorológicos e previsão do tempo.
- Evolução temporal das condições ambientais.

## 3. Contrato de entrada

API:

    GenesisEnvironment.initialize(spatial, elevation_m, config = {})

### spatial

Instância válida de `GenesisSpatial`.

A dimensão do campo é determinada pela quantidade de células acrescida de
uma linha e coluna de vértices:

    width  = cells_x + 1
    height = cells_z + 1
    count  = width * height

### elevation_m

`PackedFloat32Array` com as elevações em metros.

A ordem dos elementos segue o contrato espacial compartilhado:

    index = z * width + x

O tamanho deve corresponder exatamente à quantidade de vértices. Todos os
valores precisam ser finitos.

### config

| Parâmetro | Padrão | Unidade |
|---|---:|---|
| `reference_temperature_k` | 288.15 | K |
| `reference_elevation_m` | 0.0 | m |
| `lapse_rate_k_per_m` | 0.0065 | K/m |
| `precipitation_mm_per_hour` | 0.0 | mm/h |

Temperatura de referência deve ser finita e positiva. A elevação de referência
e a taxa térmica devem ser finitas. A precipitação deve ser finita e não
negativa.

## 4. Modelo térmico

A temperatura é calculada por vértice:

    T(h) = T_ref - Gamma * (h - h_ref)

Onde:

- `T(h)`: temperatura local em Kelvin.
- `T_ref`: temperatura de referência em Kelvin.
- `Gamma`: taxa térmica em Kelvin por metro.
- `h`: elevação local em metros.
- `h_ref`: elevação de referência em metros.

O padrão de 0.0065 K/m equivale a 6.5 K/km.

Este é um modelo linear simplificado de gradiente térmico ambiental. Não
representa uma atmosfera completa e não deve ser interpretado como uma taxa
universal aplicável a todas as condições meteorológicas.

Resultados não finitos ou temperaturas não positivas são rejeitados.

## 5. Precipitação

A precipitação é recebida em milímetros por hora e convertida para metros
por segundo:

    precipitation_m_s = (precipitation_mm_h / 1000) / 3600

Na versão 0.1, o valor é um forçamento externo uniforme, escalar e constante
para o domínio. Não representa precipitação espacialmente variável ou
meteorologia simulada.

## 6. Contrato de saída

Em caso de sucesso, o resultado contém:

| Campo | Significado |
|---|---|
| `ok` | Estado da inicialização |
| `error` | Código de erro, vazio em caso de sucesso |
| `schema` | Identificador `GENESIS_ENVIRONMENT_V0_1` |
| `grid_size` | Dimensão do campo em vértices |
| `temperature_k` | Temperatura em Kelvin por vértice |
| `precipitation_rate_m_s` | Forçamento uniforme em m/s |
| `temperature_min_k` | Temperatura mínima do domínio |
| `temperature_max_k` | Temperatura máxima do domínio |
| `reference_temperature_k` | Temperatura de referência |
| `reference_elevation_m` | Elevação de referência |
| `lapse_rate_k_per_m` | Gradiente térmico aplicado |
| `precipitation_input_mm_per_hour` | Precipitação de entrada |

O campo `provenance` identifica os modelos utilizados e declara que não há
simulação meteorológica nem simulação de umidade do solo.

Em caso de falha, o resultado contém `ok = false` e um código em `error`.

## 7. Integração com WorldGenerator

O `WorldGenerator` calcula uma única matriz de elevação final, incluindo o
entalhe dos canais fluviais.

Essa mesma matriz é utilizada por:

- malha final do terreno;
- cálculo do leito da geometria fluvial;
- inicialização do campo ambiental.

Isso evita duplicar a fórmula de entalhe e mantém a referência geométrica
compartilhada entre os sistemas.

A análise de terreno de `GenesisTerrain` continua utilizando as elevações
base de hidrologia nesta versão. Essa escolha preserva o comportamento
histórico de análise e posicionamento da vegetação. Uma migração para análise
da superfície entalhada exigirá avaliação e baseline próprios.

O resultado ambiental é disponibilizado em `environment` no dicionário
retornado por `WorldGenerator.generate()`.

`main.gd` retém esse resultado em `generated_environment`. Isso disponibiliza
o estado inicial para futuras integrações; não significa que os sistemas
ecológicos já estejam consumindo ou evoluindo essas variáveis.

## 8. Validação

Validação registrada em 28/11/2026:

| Suíte | Aprovados | Falhas |
|---|---:|---:|
| GenesisSeed | 27 | 0 |
| GenesisSpatial | 25 | 0 |
| GenesisUnits | 9 | 0 |
| GenesisPhysics | 5 | 0 |
| GenesisTerrain | 47 | 0 |
| WorldGeneration | 30 | 0 |
| BaselineMetrics | 31 | 0 |
| GenesisEnvironment | 23 | 0 |
| **Total** | **197** | **0** |

Também foram aprovados:

- Inicialização headless do projeto Godot 4.7.2.
- `git diff --check`.
- Geração de produção sem captura diagnóstica.
- Aplicação de parâmetros ambientais personalizados.
- Correspondência do campo térmico com todos os vértices da superfície final.
- Conversão de precipitação e validação de entradas.
- Determinismo e preservação do array de elevação de entrada.

Métricas observadas no baseline:

- 1.103 árvores.
- 668 células fluviais.
- 16.641 vértices do terreno.
- 32.768 triângulos.

Os fingerprints do baseline foram reportados pela suíte `test_baseline_metrics.gd`.
A validação não autoriza atualização automática dos arquivos de baseline.

## 9. Limitações e evolução

A taxa térmica linear e a precipitação uniforme são aproximações iniciais.
Não há neste módulo balanço energético, ciclo hidrológico, transporte de
umidade ou evolução temporal.

A evolução deve ocorrer por etapas verificáveis:

1. Umidade do solo com armazenamento, infiltração e drenagem.
2. Balanço hídrico e evapotranspiração.
3. Umidade atmosférica com estado físico explícito.
4. Radiação e exposição solar com geometria e tempo.
5. Vento e circulação, quando houver modelo e validação adequados.
6. Acoplamento entre clima, solo, hidrologia e organismos.

Cada nova variável deve declarar unidade, escala espacial, passo temporal,
origem dos dados, limites físicos e testes de validação.

## 10. Critério de encerramento

A versão 0.1 é considerada implementada e validada nos limites descritos
neste documento. A aprovação não representa a conclusão de uma simulação
climática completa nem dos sistemas ecológicos dependentes.
