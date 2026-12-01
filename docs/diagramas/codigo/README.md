# Nível 4 — Código do Core Backend

As três visões ampliam componentes distintos do Core Backend em [`workspace.dsl`](../../../workspace.dsl). Cada visão `image` associa um bloco Mermaid inline ao componente correspondente. Os arquivos `.mmd` da tabela são cópias dos blocos do DSL para uso em editores Mermaid. As visões usam diagramas de classes UML. O quadro delimita o componente ampliado. Os compartimentos apresentam os atributos e métodos relevantes, e as setas distinguem dependências, associações e implementação de interfaces. Os tipos externos ao componente aparecem fora do quadro. [Documentação do Structurizr sobre diagramas de código](https://docs.structurizr.com/example/code-diagram)

As visões de nível 1 a 3 descrevem a arquitetura-alvo. As visões abaixo descrevem o protótipo versionado. A comparação com `meu_pix_workspace_revisado.dsl` confirmou os três identificadores, os módulos funcionais do Core e do Serviço de Notificações e as integrações com SPI/DICT, RabbitMQ e Amazon SES. O workspace local já incorporava a decomposição da Web feita na entrega anterior. Para incluir o nível 4, bastou acrescentar as visões de imagem.

## Componentes e elementos de código

| Componente de nível 3 | Visão de nível 4 | Elementos e arquivos correspondentes | Situação de implementação |
|---|---|---|---|
| `meuPix.coreBackend.restApi` | [`Codigo_API_REST`](api-rest.mmd) | Rota Express e middleware JSON em [`main.ts`](../../../backend/src/main.ts), [`TransferenciaController`](../../../backend/src/adapters/in/http/TransferenciaController.ts) e chamada externa a [`RealizarTransferenciaPixUseCase`](../../../backend/src/application/use-cases/RealizarTransferenciaPixUseCase.ts). | Uma rota HTTP de transferência. A entrada decodifica JSON, extrai campos e converte `valor`. A validação de esquema e as rotas de conta, chaves e notificações ainda estão ausentes. |
| `meuPix.coreBackend.pixTransferManagement` | [`Codigo_Transferencias_PIX`](transferencias-pix.mmd) | [`RealizarTransferenciaPixUseCase` e `RealizarTransferenciaInput`](../../../backend/src/application/use-cases/RealizarTransferenciaPixUseCase.ts), entidade [`Conta`](../../../backend/src/domain/entities/Contas.ts) e portas [`ContaRepository`](../../../backend/src/application/ports/out/ContaRepository.ts) e [`EventPublisher`](../../../backend/src/application/ports/out/EventPublisher.ts), que declara `PixTransferidoEvent`. | Transferência local parcial. A aplicação coordena as chamadas pelas portas. Liquidação externa e acompanhamento ainda estão ausentes. |
| `meuPix.coreBackend.persistence` | [`Codigo_Persistencia`](persistencia.mmd) | [`InMemoryContaRepository`](../../../backend/src/adapters/out/memory/InMemoryContaRepository.ts) implementa a porta da aplicação [`ContaRepository`](../../../backend/src/application/ports/out/ContaRepository.ts) e armazena objetos [`Conta`](../../../backend/src/domain/entities/Contas.ts). | Contas, saldos e resolução de chave em memória. PostgreSQL, registro durável das transferências e transação de débito e crédito ainda estão ausentes. |

### API REST

A regra de transferência reside no caso de uso e na entidade de domínio. O controller chama a classe do caso de uso diretamente. A interface `RealizarTransferenciaInput` tipa os dados e o protótipo ainda não declara uma interface de porta de entrada para o caso de uso.

### Gerenciamento de Transferências PIX

O caso de uso utiliza o domínio e os contratos da aplicação. A composição em `main.ts` injeta `InMemoryContaRepository` e [`ConsoleEventPublisher`](../../../backend/src/adapters/out/memory/ConsoleEventPublisher.ts). A busca de destino hoje percorre o índice local do repositório. As relações com os módulos de contas, chaves e SPI/DICT no nível 3 representam a organização prevista.

### Persistência

O adaptador retorna referências aos objetos `Conta` guardados nos mapas. Débito e crédito já alteram esses objetos antes das duas chamadas sequenciais a `salvar`. A porta oferece gravação por conta e não tem uma operação transacional para as duas contas. O resultado de sucesso da API e a mensagem no console não constituem um registro durável da transferência.

## Executar os três fluxos

Na raiz do repositório, com Node.js e npm instalados, inicie o backend em um terminal:

```bash
npm ci --prefix backend
npm run build --prefix backend
PORT=3000 npm start --prefix backend
```

Execute as requisições em outro terminal, na ordem abaixo e com uma instância recém-iniciada. A conta de Ana começa com saldo de 1000, e a de Carlos, com 250. Reiniciar o processo restaura os dados em memória.

### 1. Transferência local concluída

```bash
curl -sS -i http://localhost:3000/pix/transferencias \
  -H 'Content-Type: application/json' \
  --data '{"contaOrigemId":"conta-1","chaveDestino":"carlos@email.com","valor":100}'
```

1. A rota decodifica o JSON e chama `TransferenciaController.criar`, que converte o valor e delega a `RealizarTransferenciaPixUseCase.executar`.
2. Pela porta `ContaRepository`, o adaptador em memória encontra origem e destino. O caso de uso verifica que as contas são distintas. `Conta` verifica o valor positivo e, no débito, se o saldo atual é maior que zero.
3. O caso de uso debita 100 da origem, credita 100 no destino e chama `salvar` para cada conta. Em seguida, aguarda `EventPublisher.publicarPixTransferido`, implementado pelo adaptador de console.
4. O HTTP retorna **201**, `status: "CONCLUIDA"`, `origemId: "conta-1"`, `destinoId: "conta-2"`, `valor: 100` e `saldoOrigemAtual: 900`. O console registra um `PixTransferido`. O saldo 350 do destino permanece na memória e o endpoint retorna somente o saldo da origem.

**Arquivos:** [rota e composição](../../../backend/src/main.ts), [controller](../../../backend/src/adapters/in/http/TransferenciaController.ts), [caso de uso](../../../backend/src/application/use-cases/RealizarTransferenciaPixUseCase.ts), [entidade](../../../backend/src/domain/entities/Contas.ts), [repositório](../../../backend/src/adapters/out/memory/InMemoryContaRepository.ts), [publicador](../../../backend/src/adapters/out/memory/ConsoleEventPublisher.ts).

### 2. Chave PIX de destino desconhecida

```bash
curl -sS -i http://localhost:3000/pix/transferencias \
  -H 'Content-Type: application/json' \
  --data '{"contaOrigemId":"conta-1","chaveDestino":"inexistente@exemplo.com","valor":25}'
```

1. O controller delega ao caso de uso. A porta `ContaRepository` encontra a origem e o adaptador em memória retorna `null` em `buscarPorChavePix`.
2. O caso de uso exige uma conta de destino local. Lança o erro antes de chamar débito, crédito, gravação ou a porta `EventPublisher`.
3. O controller retorna **400** com `{"erro":"Conta destino não encontrada"}`. A resolução de chave externa via DICT ainda está ausente.

**Arquivos:** [controller](../../../backend/src/adapters/in/http/TransferenciaController.ts), [caso de uso](../../../backend/src/application/use-cases/RealizarTransferenciaPixUseCase.ts), [porta de repositório](../../../backend/src/application/ports/out/ContaRepository.ts), [adaptador em memória](../../../backend/src/adapters/out/memory/InMemoryContaRepository.ts).

### 3. Rejeição de transferência de valor zero

```bash
curl -sS -i http://localhost:3000/pix/transferencias \
  -H 'Content-Type: application/json' \
  --data '{"contaOrigemId":"conta-1","chaveDestino":"carlos@email.com","valor":0}'
```

1. O controller converte o valor para número. O caso de uso resolve as duas contas pela porta `ContaRepository` e pelo adaptador em memória.
2. Ao tentar debitar, `Conta.debitar` aplica a regra de valor positivo e lança um erro. O fluxo termina antes de creditar, salvar ou publicar pela porta `EventPublisher`.
3. O controller retorna **400** com `{"erro":"O valor da transferência precisa ser maior que 0"}`. Para observar o saldo após as duas rejeições, repita a primeira requisição com `valor: 25`, sem reiniciar. O resultado esperado é **201**, saldo da origem de 875 e apenas dois eventos no console, um para cada sucesso.

**Arquivos:** [controller](../../../backend/src/adapters/in/http/TransferenciaController.ts), [caso de uso](../../../backend/src/application/use-cases/RealizarTransferenciaPixUseCase.ts), [entidade](../../../backend/src/domain/entities/Contas.ts), [repositório](../../../backend/src/adapters/out/memory/InMemoryContaRepository.ts).

## Validar o workspace e abrir as visões

Na raiz do repositório:

```bash
docker run --rm --network none \
  -v "$PWD:/workspace:ro" structurizr/structurizr \
  validate -workspace /workspace/workspace.dsl
```

Abra o workspace no Structurizr Local conforme o [README principal](../../../README.md). Navegue para `Componentes_Core_Backend` e dê duplo clique na API REST, no Módulo de Gerenciamento de Transferências PIX ou no Módulo de Persistência. Cada componente abre sua própria visão de código. O Structurizr Local carrega a renderização do Mermaid pelo serviço configurado em `mermaid.url` no DSL. A configuração atual usa `https://mermaid.ink`, então a visualização requer acesso a esse serviço.

## Divergências para a entrega

| Tema | Arquitetura documentada | Estado do protótipo |
|---|---|---|
| Contrato HTTP | Consultas, chaves, transferências e notificações via API REST. | Somente `POST /pix/transferencias`, em HTTP local. O controller converte com `Number` e falta validação de tipos, campos obrigatórios e valor finito. |
| Saldo e atomicidade | A documentação prevê saldo suficiente e débito e crédito atômicos. | `Conta.debitar` verifica `saldo <= 0`, sem comparar saldo e valor. Um saldo positivo pode ficar negativo. As mutações são em memória, as gravações são separadas e falta rollback ou uma transação de banco. |
| Persistência e liquidação | PostgreSQL para os registros e SPI/DICT simulado para chaves externas e liquidação. | Mapas em memória para contas e chaves locais. Faltam registro durável, extrato e integração SPI/DICT. |
| Mensageria e notificações | RabbitMQ, Worker e Amazon SES. | `PixTransferido` é registrado em console pelo adaptador chamado no próprio fluxo HTTP. Faltam o publicador RabbitMQ, o consumo, o registro de comprovantes e a entrega. |
| Aplicação Web | SPA Vue.js/TypeScript. | A árvore versionada contém somente o backend. |
| Imagens de nível 1 a 3 | Os diagramas atuais vêm do DSL. | Os PNGs e as legendas de `docs/diagramas/images/` ainda são exportações anteriores. As três visões de nível 4 estão definidas em Mermaid no DSL. |
