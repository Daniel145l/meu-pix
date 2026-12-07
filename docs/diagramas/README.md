# Meu Pix - Sistema Bancário e PIX

Repositório oficial do projeto final da disciplina de **Arquitetura de Software**, desenvolvido com foco no domínio de **Sistema Bancário e PIX**.

## Sobre o Projeto

O **Meu Pix** é uma carteira digital que simula contas bancárias, gerenciamento de chaves PIX e transferências instantâneas. O sistema foi projetado para permitir que correntistas consultem saldo e extrato, cadastrem e gerenciem chaves PIX, realizem transferências instantâneas de forma segura e recebam notificações assíncronas das operações concluídas.

## Estilo Arquitetural: Arquitetura Hexagonal (Ports and Adapters)

O núcleo da aplicação (**Core Backend**) adota **majoritariamente os princípios da Arquitetura Hexagonal**, complementado por comunicação orientada a eventos para notificações assíncronas.

* **Por que essa escolha?** O domínio de negócio (regras de contas, chaves PIX, validação de saldo e liquidação de transferências) fica completamente isolado de detalhes tecnológicos externos (como frameworks web, bancos de dados, filas de mensageria ou o simulador do SPI/DICT do BACEN).
* **Vantagens:** Facilidade para testar regras de negócio de forma isolada, baixo acoplamento e flexibilidade para substituir adaptadores de entrada (REST APIs) e de saída (PostgreSQL, RabbitMQ, Gateway SPI/DICT) sem impactar o núcleo da aplicação.

## Escopo funcional

O escopo funcional documentado e implementado parcialmente compreende:

1. **Gerenciamento de Contas e Saldo:**
   * Consulta de saldo em tempo real e visualização do extrato de movimentações.
2. **Gerenciamento de Chaves PIX:**
   * Cadastro, listagem e exclusão de chaves PIX vinculadas à conta (CPF, E-mail, Telefone, Chave Aleatória).
3. **Realização de Transferência PIX:**
   * Consulta e resolução de chave de destino (incluindo integração simulada com DICT/SPI).
   * Validação de saldo suficiente e efetivação transacional (débito na origem e crédito no destino).
4. **Notificações de Operações:**
   * Publicação de eventos de domínio (`PixEnviado`, `PixRecebido`) e processamento assíncrono para geração de comprovantes e envio de notificações ao usuário.

## Modelagem Arquitetural (C4 Model & Structurizr)

A documentação arquitetural do sistema segue o **Modelo C4** definido em [`workspace.dsl`](../../workspace.dsl), com as visões de Contexto, Containers, Componentes e Código. As três primeiras descrevem a arquitetura-alvo. O nível 4 documenta o protótipo implementado.

Os PNGs em `images/` são exportações anteriores à adoção do DSL revisado. Está pendente reexportar, no Structurizr em modo escuro, os cinco diagramas (`Contexto`, `Containers`, `Componentes_Core_Backend`, `Componentes_Aplicacao_Web` e `Componentes_Servico_Notificacoes`) e suas cinco legendas (`*-dark-key.png`).

### Nível 1 — Diagrama de Contexto
Apresenta o **Meu Pix**, o **Usuário do Banco**, o **Simulador SPI / DICT (BACEN)** e o **Amazon SES**, que entrega os e-mails de notificação.

### Nível 2 — Diagrama de Containers
Detalha as unidades executáveis e armazenamentos do sistema: **Aplicação Web** (Vue.js / TypeScript), **Core Backend** (Node.js / Express / TypeScript em Arquitetura Hexagonal), **Message Broker** (RabbitMQ), **Serviço de Notificações** (Node.js Worker / TypeScript) e **Banco de Dados** (PostgreSQL / Supabase).

### Nível 3 — Diagramas de Componentes

#### Core Backend (Arquitetura Hexagonal)
A API REST encaminha as operações aos módulos de contas e saldo, chaves, transferências e consulta de notificações. A visão agrupa as saídas da Arquitetura Hexagonal nos módulos de persistência, integração SPI/DICT e publicação de eventos no RabbitMQ.

#### Aplicação Web (SPA)
A visão `Componentes_Aplicacao_Web` amplia o container Aplicação Web (Vue.js / TypeScript). Cada componente funcional coordena as ações do usuário e o estado do próprio fluxo, como carregamento, resultado e erro. O cliente da API concentra o transporte HTTP/JSON para os quatro fluxos.

| Componente | Responsabilidade | Principais relações | Situação de implementação |
|---|---|---|---|
| Consulta de Contas e Movimentações | Carregar saldo e extrato da conta e atualizar os dados exibidos. | Usuário consulta saldo e extrato. Cliente da API executa as consultas. Transferência PIX solicita atualização após sucesso. | Proposto. Consultas REST ainda ausentes no protótipo. |
| Gestão de Chaves PIX | Coordenar listagem, cadastro e exclusão das chaves vinculadas à conta. | Usuário gerencia as chaves. Cliente da API executa consultas e alterações. | Proposto. Operações REST de gestão de chaves ainda ausentes no protótipo. |
| Transferência PIX | Coordenar a entrada e confirmação dos dados, a submissão e a apresentação do resultado da transferência. | Usuário inicia e confirma o envio. Cliente da API submete a transferência. Consulta de Contas e Movimentações atualiza saldo e extrato após sucesso. | Proposto no frontend. O protótipo backend expõe `POST /pix/transferencias` para transferências entre contas em memória. |
| Consulta de Notificações | Carregar notificações recentes e comprovantes já registrados para apresentação ao usuário. | Usuário consulta os registros. Cliente da API consulta o Core Backend, que lê os dados registrados pelo Serviço de Notificações. | Proposto. Consulta REST e processamento assíncrono ainda ausentes no protótipo. |
| Cliente de Comunicação com a API | Montar requisições, interpretar respostas JSON e padronizar erros de comunicação. | Atende aos quatro componentes funcionais e chama `meuPix.coreBackend.restApi` via REST, com JSON sobre HTTPS na arquitetura proposta. | Proposto. O endpoint de transferência existente roda localmente com Express e HTTP. |

A área de contas da versão revisada reunia saldo, extrato e notificações em uma descrição de interface. Saldo e extrato continuam juntos porque compartilham a leitura da conta e a atualização após transferências. A consulta de notificações tem seu próprio ciclo de carregamento, pois depende de registros produzidos de forma assíncrona. A área de operações PIX agrupava a manutenção das chaves da conta com o envio de dinheiro. A gestão de chaves e a confirmação de transferências passam a ter fluxos próprios. A resolução da chave de destino e a liquidação continuam no Core Backend.

O estado de carregamento, resultado e erro pertence ao fluxo que o utiliza. O escopo e o protótipo atual não justificam um componente de sessão ou de estado global. A única saída da Aplicação Web na visão é a API REST do Core Backend. O caminho assíncrono via RabbitMQ e a integração com Amazon SES pertencem à visão do Serviço de Notificações.

O repositório contém código em [`backend/src`](../../backend/src), com o [endpoint de transferência](../../backend/src/main.ts) e adaptadores em memória e console. A árvore versionada não contém uma aplicação Vue nem um cliente HTTP de frontend. O protótipo registra `PixTransferido` no console, enquanto o DSL revisado modela eventos como `PixEnviado`, `PixRecebido` e `ChavePixCadastrada` no RabbitMQ.

A documentação anterior descrevia componentes Web como telas, usava nomes antigos para o Core e o Serviço de Notificações, omitia o SES no contexto e apontava para PNGs em caminhos desatualizados. O README principal também apresentava funcionalidades planejadas como implementadas e descrevia a visão de componentes como futura.

#### Serviço de Notificações (Worker)
O módulo de consumo recebe eventos do RabbitMQ e os encaminha ao módulo de processamento. O processamento solicita o registro de notificações e comprovantes no PostgreSQL e aciona o módulo de entrega, que solicita o envio de e-mails ao Amazon SES. A Aplicação Web consulta os registros pela API REST do Core Backend.

### Nível 4 — Diagramas de Código

As seis visões de código detalham API REST, Transferências PIX, Persistência, Chaves PIX, integração com o DICT simulado e Publicação de Eventos. O Structurizr desenha as visões diretamente a partir do DSL, e os arquivos Mermaid trazem os diagramas de classes correspondentes. [Diagramas de código, rastreabilidade, validação e demonstração dos fluxos](codigo/README.md).

## Estrutura do Repositório

```
├── workspace.dsl         # Visões do modelo C4 (Níveis 1 a 4)
├── README.md             # Documentação principal do projeto
├── docs/                 # Decisões arquiteturais e imagens exportadas dos diagramas
└── backend/src/          # Código-fonte do protótipo de transferência PIX
```

## Equipe e Divisão de Atividades

* As decisões arquiteturais detalhadas estão documentadas em `docs/DECISOES-ARQUITETURAIS.md`.
* A divisão de tarefas e o acompanhamento do desenvolvimento são gerenciados através das *Issues* e *Projects* deste repositório no GitHub.
