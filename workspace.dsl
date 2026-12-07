workspace "Meu Pix - Sistema Bancário e PIX" "Documentação arquitetural (Modelo C4) do projeto final de Arquitetura de Software." {

    !identifiers hierarchical

    model {
        # ---------------------------------------------------------------
        # Pessoas
        # ---------------------------------------------------------------
        usuario = person "Usuário do Banco" "Correntista que consulta saldo e extrato, gerencia chaves PIX, realiza transferências e recebe notificações das operações concluídas."

        # ---------------------------------------------------------------
        # Sistemas externos
        # ---------------------------------------------------------------
        spi = softwareSystem "Simulador SPI / DICT (BACEN)" "Sistema externo simulado: o DICT resolve chaves PIX de outras instituições e o SPI liquida ordens PIX interbancárias." {
            tags "Sistema Externo"
        }

        amazonSes = softwareSystem "Amazon Simple Email Service (SES)" "Serviço externo da AWS utilizado para enviar e-mails transacionais, como avisos de transferência e notificações de operações concluídas." {
            tags "Sistema Externo"
        }

        # ---------------------------------------------------------------
        # Sistema em foco
        # ---------------------------------------------------------------
        meuPix = softwareSystem "Meu Pix" "Aplicação de simulação de carteira digital e pagamentos instantâneos. Permite que usuários gerenciem suas contas, consultem saldo, cadastrem e gerenciem chaves PIX e realizem transferências instantâneas." {

            webapp = container "Aplicação Web" "Interface SPA para consultar saldo e extrato, gerenciar chaves PIX, enviar PIX e visualizar notificações." "Vue.js / TypeScript" {
                tags "Web Browser"

                accountQueries = component "Consulta de Contas e Movimentações" "Coordena o carregamento e a atualização do saldo e do extrato da conta, incluindo o estado e os erros da consulta." "Lógica da SPA / TypeScript"
                pixKeys = component "Gestão de Chaves PIX" "Coordena a listagem, o cadastro e a exclusão de chaves da conta e apresenta o resultado de cada operação." "Lógica da SPA / TypeScript"
                pixTransfer = component "Transferência PIX" "Coordena a entrada e a confirmação dos dados de envio, submete a transferência e apresenta o resultado devolvido pelo Core Backend." "Lógica da SPA / TypeScript"
                notificationQueries = component "Consulta de Notificações" "Carrega notificações recentes e comprovantes registrados e controla seu estado de apresentação." "Lógica da SPA / TypeScript"
                httpClient = component "Cliente de Comunicação com a API" "Monta requisições HTTP, interpreta respostas JSON e padroniza erros de comunicação com o Core Backend." "Cliente HTTP / TypeScript"

                accountQueries -> httpClient "Solicita saldo e extrato da conta"
                pixKeys -> httpClient "Solicita listagem, cadastro e exclusão de chaves PIX"
                pixTransfer -> httpClient "Submete os dados da transferência PIX"
                notificationQueries -> httpClient "Solicita notificações"
            }

            coreBackend = container "Core Backend" "Núcleo de negócio do Meu Pix, organizado segundo a Arquitetura Hexagonal. Disponibiliza a API REST e reúne os módulos responsáveis pelas contas, chaves PIX e transferências. As integrações externas e o acesso à persistência são realizados por meio de mecanismos de saída desacoplados do domínio." "Node.js / Express / TypeScript" {
                tags "Hexagonal"

                # Componentes organizados por responsabilidade funcional
                restApi = component "API REST" "Recebe as requisições da aplicação web e encaminha cada operação para o módulo de negócio correspondente." "Camada de entrada"

                accountManagement = component "Módulo de Gerenciamento de Contas e Saldo" "Gerencia as operações relacionadas às contas dos usuários, incluindo consulta de saldo e histórico de movimentações." "Módulo de negócio"

                pixKeyManagement = component "Módulo de Gerenciamento de Chaves PIX" "Gerencia o ciclo de vida das chaves PIX dos usuários, incluindo cadastro, consulta, validação e exclusão." "Módulo de negócio"

                pixTransferManagement = component "Módulo de Gerenciamento de Transferências PIX" "Coordena as transferências PIX, incluindo validações, verificação de saldo, débito, crédito e acompanhamento da liquidação." "Módulo de negócio"

                spiDictIntegration = component "Módulo de Integração SPI/DICT" "Concentra a comunicação com o DICT para operações envolvendo chaves e com o SPI para envio e liquidação de transferências." "Módulo de integração"

                persistence = component "Módulo de Persistência" "Realiza o acesso aos dados de usuários, contas, saldos, chaves PIX e transações, mantendo os detalhes do banco de dados fora dos módulos de negócio." "Módulo de infraestrutura"

                eventManagement = component "Módulo de Gerenciamento de Eventos" "Publica eventos de domínio relacionados às operações realizadas, permitindo que outros serviços reajam de forma assíncrona." "Módulo de integração"

                notificationManagement = component "Módulo de Consulta de Notificações" "Disponibiliza as notificações e os comprovantes registrados para consulta pelo usuário na aplicação web." "Módulo de negócio"

                # Dependências entre os módulos
                restApi -> accountManagement "Encaminha consultas de contas, saldo e extrato"
                restApi -> pixKeyManagement "Encaminha operações de gerenciamento de chaves PIX"
                restApi -> pixTransferManagement "Encaminha solicitações de transferência PIX"
                restApi -> notificationManagement "Encaminha consultas de notificações e comprovantes"

                accountManagement -> persistence "Consulta dados de contas, saldos e movimentações"
                pixKeyManagement -> persistence "Consulta e registra dados das chaves PIX"
                pixKeyManagement -> spiDictIntegration "Realiza operações de chave que exigem comunicação com o DICT"

                pixTransferManagement -> accountManagement "Consulta saldo e solicita operações sobre as contas"
                pixTransferManagement -> pixKeyManagement "Obtém informações necessárias sobre a chave de destino"
                pixTransferManagement -> spiDictIntegration "Solicita consulta de chave externa e liquidação da transferência"
                pixTransferManagement -> persistence "Registra informações da transferência"
                pixTransferManagement -> eventManagement "Solicita a publicação dos eventos da transferência"
                notificationManagement -> persistence "Consulta notificações e comprovantes registrados"
            }

            broker = container "Message Broker" "Fila ou tópico de eventos de domínio, como PixEnviado, PixRecebido e ChavePixCadastrada. Desacopla os serviços produtores dos consumidores de eventos." "RabbitMQ" {
                tags "Fila"
            }

            notificationWorker = container "Serviço de Notificações" "Consome eventos de domínio de forma assíncrona, prepara comprovantes e notificações de operações e coordena sua entrega ao usuário." "Node.js Worker / TypeScript" {

                eventConsumption = component "Módulo de Consumo de Eventos" "Recebe os eventos publicados pelo Core Backend e identifica as notificações que precisam ser processadas." "Módulo de integração"

                notificationProcessing = component "Módulo de Processamento de Notificações" "Interpreta os eventos, prepara os dados das notificações e gera os comprovantes das operações." "Módulo de negócio"

                notificationStorage = component "Módulo de Registro de Notificações" "Armazena as notificações e os comprovantes para consulta posterior pelo usuário." "Módulo de persistência"

                notificationDelivery = component "Módulo de Entrega de Notificações" "Coordena o envio de notificações ao usuário pelos canais disponíveis, incluindo notificações na aplicação e e-mail." "Módulo de integração"

                eventConsumption -> notificationProcessing "Encaminha os eventos recebidos"
                notificationProcessing -> notificationStorage "Solicita o registro da notificação e do comprovante"
                notificationProcessing -> notificationDelivery "Solicita a entrega da notificação"
            }

            database = container "Banco de Dados" "Armazena usuários, contas, saldos, chaves PIX, transações, notificações e comprovantes." "PostgreSQL (Supabase)" {
                tags "Banco de Dados"
            }
        }


        # ---------------------------------------------------------------
        # Relações — nível de Contexto
        # ---------------------------------------------------------------
        usuario -> meuPix "Consulta informações, notificações, gerencia chaves PIX e realiza transferências"
        meuPix -> usuario "Disponibiliza informações e notificações sobre as operações"
        meuPix -> spi "Consulta chaves no DICT e envia ordens ao SPI" "JSON / HTTPS"
        meuPix -> amazonSes "Utiliza o serviço de envio de e-mails transacionais" "HTTPS"

        # ---------------------------------------------------------------
        # Relações — nível de Container
        # ---------------------------------------------------------------
        usuario -> meuPix.webapp "Acessa pelo navegador" "HTTPS"
        meuPix.webapp -> meuPix.coreBackend "Realiza consultas e solicita operações por meio da API REST" "JSON / HTTPS"
        meuPix.coreBackend -> meuPix.database "Consulta e registra dados de contas, chaves e transações" "SQL / TCP"
        meuPix.coreBackend -> meuPix.broker "Publica eventos de domínio após as operações" "AMQP (assíncrono)"
        meuPix.notificationWorker -> meuPix.broker "Consome eventos de domínio" "AMQP (assíncrono)"
        meuPix.notificationWorker -> meuPix.database "Registra notificações e comprovantes" "SQL / TCP"
        meuPix.coreBackend -> spi "Consulta chaves no DICT e envia ordens ao SPI" "JSON / HTTPS
        meuPix.notificationWorker -> amazonSes "Solicita o envio de e-mails transacionais" "HTTPS / API AWS"
        amazonSes -> usuario "Entrega e-mails de notificação" "E-mail"

        # ---------------------------------------------------------------
        # Relações — nível de Componentes
        # ---------------------------------------------------------------
        usuario -> meuPix.webapp.accountQueries "Consulta saldo e extrato"
        usuario -> meuPix.webapp.pixKeys "Gerencia as chaves PIX da conta"
        usuario -> meuPix.webapp.pixTransfer "Inicia e confirma transferências PIX"
        usuario -> meuPix.webapp.notificationQueries "Consulta notificações e comprovantes"

        meuPix.webapp.httpClient -> meuPix.coreBackend.restApi "Envia consultas e solicita operações à API REST" "JSON / HTTPS"

        meuPix.coreBackend.persistence -> meuPix.database "Lê e grava dados do sistema" "SQL / TCP"
        meuPix.coreBackend.spiDictIntegration -> spi "Consulta chaves no DICT e solicita operações ao SPI" "JSON / HTTPS"
        meuPix.coreBackend.eventManagement -> meuPix.broker "Publica eventos de domínio" "AMQP"

        meuPix.broker -> meuPix.notificationWorker.eventConsumption "Entrega eventos de domínio" "AMQP"
        meuPix.notificationWorker.notificationStorage -> meuPix.database "Armazena notificações e comprovantes" "SQL / TCP"
        meuPix.notificationWorker.notificationDelivery -> amazonSes "Solicita o envio de e-mails transacionais" "HTTPS / API AWS"

    }

    views {
        properties {
            "mermaid.url" "https://mermaid.ink"
            "mermaid.format" "svg"
        }

        systemContext meuPix "Contexto" "Nível 1 (C4) — o Meu Pix, seus usuários e os sistemas externos com os quais se comunica." {
            include *
            autoLayout lr
        }

        container meuPix "Containers" "Nível 2 (C4) — unidades executáveis do Meu Pix, suas tecnologias e mecanismos de comunicação." {
            include *
            autoLayout lr
        }

        component meuPix.coreBackend "Componentes_Core_Backend" "Nível 3 (C4) — módulos lógicos do Core Backend, organizados por responsabilidades funcionais e integrados segundo a Arquitetura Hexagonal." {
            include *
            autoLayout lr
        }

        component meuPix.webapp "Componentes_Aplicacao_Web" "Nível 3 (C4) — arquitetura proposta da Aplicação Web, com os fluxos funcionais e a integração com a API REST." {
            include meuPix.webapp.accountQueries meuPix.webapp.pixKeys meuPix.webapp.pixTransfer meuPix.webapp.notificationQueries meuPix.webapp.httpClient
            include usuario meuPix.coreBackend.restApi
            autoLayout lr
        }

        component meuPix.notificationWorker "Componentes_Servico_Notificacoes" "Nível 3 (C4) — módulos lógicos responsáveis pelo processamento, registro e entrega de notificações." {
            include *
            autoLayout lr
        }

        image meuPix.coreBackend.restApi "Codigo_API_REST" {
            mermaid """
                classDiagram
                    direction TB

                    namespace API_REST {
                        class Main["main.ts"] {
                            <<module>>
                        }

                        class TransferenciaController {
                            +criar(req: Request, res: Response) Promise~Response~
                        }

                        class ContaController {
                            +extrato(req: Request, res: Response) Promise~Response~
                        }

                        class ChavePixController {
                            +cadastrar(req: Request, res: Response) Promise~Response~
                            +listar(req: Request, res: Response) Promise~Response~
                        }
                    }

                    class RealizarTransferenciaPixUseCase
                    class ConsultarExtratoUseCase {
                        +executar(contaId: string)
                    }
                    class CadastrarChavePixUseCase
                    class ListarChavesPixUseCase

                    Main ..> TransferenciaController : chama criar
                    Main ..> ContaController : chama extrato
                    Main ..> ChavePixController : chama cadastrar e listar
                    TransferenciaController ..> RealizarTransferenciaPixUseCase : chama executar
                    ContaController ..> ConsultarExtratoUseCase : chama executar
                    ChavePixController ..> CadastrarChavePixUseCase : chama ao cadastrar
                    ChavePixController ..> ListarChavesPixUseCase : chama ao listar
                    note for Main "Middleware express.json() e rotas"
                    note for TransferenciaController "POST /pix/transferencias"
                    note for ContaController "GET /contas/:contaId/extrato"
                    note for ChavePixController "POST /contas/:contaId/chaves-pix<br/>GET /contas/:contaId/chaves-pix"
            """
            title "Nível 4 — API REST"
            description "Rotas Express e ligação dos controllers aos casos de uso do protótipo."
        }

        image meuPix.coreBackend.pixTransferManagement "Codigo_Transferencias_PIX" {
            mermaid """
                classDiagram
                    direction TB

                    namespace Gerenciamento_de_Transferencias_PIX {
                        class RealizarTransferenciaPixUseCase {
                            +executar(input: RealizarTransferenciaInput)
                        }

                        class RealizarTransferenciaInput {
                            <<interface>>
                            +string contaOrigemId
                            +string chaveDestino
                            +number valor
                        }
                    }

                    class Conta {
                        +number saldo
                        +debitar(valor: number) void
                        +creditar(valor: number) void
                    }

                    class ContaRepository {
                        <<interface>>
                    }

                    class TransacaoRepository {
                        <<interface>>
                    }

                    class EventPublisher {
                        <<interface>>
                    }

                    class Transacao

                    RealizarTransferenciaPixUseCase ..> RealizarTransferenciaInput : recebe
                    RealizarTransferenciaPixUseCase ..> Conta : debita e credita
                    RealizarTransferenciaPixUseCase ..> ContaRepository : busca e salva contas locais
                    RealizarTransferenciaPixUseCase ..> Transacao : cria
                    RealizarTransferenciaPixUseCase ..> TransacaoRepository : registra a transação
                    RealizarTransferenciaPixUseCase ..> EventPublisher : publica envio e recebimento
                    note for RealizarTransferenciaPixUseCase "PIX entre contas do Meu Pix.<br/>Registra a transação antes de publicar os eventos."
            """
            title "Nível 4 — Gerenciamento de Transferências PIX"
            description "Transferência local, regras de saldo, registro e dependências do caso de uso."
        }

        image meuPix.coreBackend.persistence "Codigo_Persistencia" {
            mermaid """
                classDiagram
                    direction TB

                    namespace Persistencia {
                        class InMemoryContaRepository {
                            -Map contas
                            -Map chavesPix
                        }

                        class InMemoryChavePixRepository {
                            -Map chavesPix
                        }

                        class InMemoryTransacaoRepository {
                            -Transacao[] transacoes
                        }
                    }

                    class ContaRepository {
                        <<interface>>
                        +buscarPorId(id: string) Promise~Conta | null~
                        +buscarPorChavePix(chave: string) Promise~Conta | null~
                        +salvar(conta: Conta) Promise~void~
                    }

                    class ChavePixRepository {
                        <<interface>>
                        +buscarPorValor(valor: string) Promise~ChavePix | null~
                        +listarPorConta(contaId: string) Promise~ChavePix[]~
                        +salvar(chave: ChavePix) Promise~void~
                    }

                    class TransacaoRepository {
                        <<interface>>
                        +registrar(transacao: Transacao) Promise~void~
                        +listarPorConta(contaId: string) Promise~Transacao[]~
                    }

                    class Conta {
                        +string id
                    }

                    class ChavePix

                    class Transacao {
                        +string id
                        +string origemId
                        +string destinoId
                        +string chaveDestino
                        +number valor
                        +string dataHora
                    }

                    InMemoryContaRepository ..|> ContaRepository : implementa
                    InMemoryChavePixRepository ..|> ChavePixRepository : implementa
                    InMemoryTransacaoRepository ..|> TransacaoRepository : implementa
                    InMemoryContaRepository --> Conta : indexa por ID
                    InMemoryContaRepository ..> ChavePix : usa contaId para localizar o destino
                    InMemoryChavePixRepository --> ChavePix : indexa por valor
                    InMemoryTransacaoRepository --> Transacao : registra e lista por conta
                    note for InMemoryChavePixRepository "main.ts injeta o mesmo Map de chaves<br/>nos repositórios de contas e de chaves."
                    note for InMemoryTransacaoRepository "O extrato usa as transações de origem e destino."
            """
            title "Nível 4 — Persistência"
            description "Contratos e implementações em memória para contas, chaves e transações."
        }

        image meuPix.coreBackend.pixKeyManagement "Codigo_Chaves_PIX" {
            mermaid """
                classDiagram
                    direction TB

                    namespace Gerenciamento_de_Chaves_PIX {
                        class CadastrarChavePixUseCase {
                            +executar(input: CadastrarChavePixInput)
                        }

                        class CadastrarChavePixInput {
                            <<interface>>
                            +string contaId
                            +string tipo
                            +string valor?
                        }

                        class ListarChavesPixUseCase {
                            +executar(contaId: string)
                        }

                        class ChavePix {
                            +string valor
                            +TipoChavePix tipo
                            +string contaId
                            +criar(tipo: string, valor: string | undefined, contaId: string) ChavePix$
                        }
                    }

                    class ContaRepository {
                        <<interface>>
                    }

                    class ChavePixRepository {
                        <<interface>>
                    }

                    class SpiGateway {
                        <<interface>>
                    }

                    class EventPublisher {
                        <<interface>>
                    }

                    CadastrarChavePixUseCase ..> CadastrarChavePixInput : recebe
                    CadastrarChavePixUseCase ..> ContaRepository : verifica a conta
                    ListarChavesPixUseCase ..> ContaRepository : verifica a conta
                    CadastrarChavePixUseCase ..> ChavePix : cria e valida o formato
                    CadastrarChavePixUseCase ..> ChavePixRepository : verifica limite e duplicidade local e salva
                    ListarChavesPixUseCase ..> ChavePixRepository : lista por conta
                    CadastrarChavePixUseCase ..> SpiGateway : consulta duplicidade externa
                    CadastrarChavePixUseCase ..> EventPublisher : publica após salvar
                    note for CadastrarChavePixUseCase "Limite de cinco chaves por conta."
                    note for ChavePix "Tipos aceitos: CPF, e-mail, telefone e aleatória."
            """
            title "Nível 4 — Gerenciamento de Chaves PIX"
            description "Casos de uso de cadastro e listagem, entidade ChavePix e portas usadas pelo protótipo."
        }

        image meuPix.coreBackend.spiDictIntegration "Codigo_Integracao_DICT" {
            mermaid """
                classDiagram
                    direction TB

                    namespace Integracao_SPI_DICT {
                        class SpiGateway {
                            <<interface>>
                            +consultarChave(chave: string) Promise~ChaveEmOutraInstituicao | null~
                        }

                        class ChaveEmOutraInstituicao {
                            <<interface>>
                            +string chave
                            +string instituicao
                        }

                        class SimuladorSpiGateway {
                            -Map chavesDeOutrasInstituicoes
                        }
                    }

                    class CadastrarChavePixUseCase

                    CadastrarChavePixUseCase ..> SpiGateway : consulta a chave antes de salvar
                    SimuladorSpiGateway ..|> SpiGateway : implementa
                    SpiGateway ..> ChaveEmOutraInstituicao : retorna quando encontra a chave
                    note for SimuladorSpiGateway "Adaptador injetado em main.ts.<br/>Consulta um mapa em memória que simula o DICT."
                    note for CadastrarChavePixUseCase "Recusa o cadastro se o DICT simulado indicar que a chave pertence a outra instituição."
            """
            title "Nível 4 — Integração com o DICT simulado"
            description "Porta SpiGateway e adaptador em memória consultado durante o cadastro de chaves."
        }

        image meuPix.coreBackend.eventManagement "Codigo_Publicacao_Eventos" {
            mermaid """
                classDiagram
                    direction TB

                    namespace Gerenciamento_de_Eventos {
                        class EventPublisher {
                            <<interface>>
                            +publicarPixTransferido(evento: PixTransferidoEvent) Promise~void~
                            +publicarPixRecebido(evento: PixRecebidoEvent) Promise~void~
                            +publicarChavePixCadastrada(evento: ChavePixCadastradaEvent) Promise~void~
                        }

                        class ConsoleEventPublisher

                        class PixTransferidoEvent {
                            <<interface>>
                            +string origemId
                            +string destinoId
                            +string chaveDestino
                            +number valor
                            +string dataHora
                        }

                        class PixRecebidoEvent {
                            <<interface>>
                            +string destinoId
                            +string origemId
                            +number valor
                            +string dataHora
                        }

                        class ChavePixCadastradaEvent {
                            <<interface>>
                            +string contaId
                            +string chave
                            +string tipo
                            +string dataHora
                        }
                    }

                    namespace Arquitetura_Proposta {
                        class RabbitMqEventPublisher {
                            <<proposto>>
                        }
                    }

                    class RealizarTransferenciaPixUseCase
                    class CadastrarChavePixUseCase

                    RealizarTransferenciaPixUseCase ..> EventPublisher : publica eventos de envio e recebimento
                    CadastrarChavePixUseCase ..> EventPublisher : publica evento de cadastro
                    ConsoleEventPublisher ..|> EventPublisher : implementa no protótipo
                    RabbitMqEventPublisher ..|> EventPublisher : implementação proposta
                    EventPublisher ..> PixTransferidoEvent : recebe
                    EventPublisher ..> PixRecebidoEvent : recebe
                    EventPublisher ..> ChavePixCadastradaEvent : recebe
                    note for ConsoleEventPublisher "Adaptador injetado em main.ts.<br/>Registra os eventos no console."
                    note for RabbitMqEventPublisher "Adaptador proposto para publicar eventos no RabbitMQ via AMQP."
            """
            title "Nível 4 — Publicação de Eventos"
            description "Contrato de publicação, eventos do protótipo, adaptador de console e proposta de integração com RabbitMQ."
        }

        styles {
            element "Element" {
                color #ffffff
            }
            element "Person" {
                background #08427b
                shape Person
            }
            element "Software System" {
                background #1168bd
            }
            element "Sistema Externo" {
                background #999999
            }
            element "Container" {
                background #438dd5
            }
            element "Component" {
                background #85bbf0
                color #000000
            }
            element "Web Browser" {
                shape WebBrowser
            }
            element "Hexagonal" {
                shape Hexagon
            }
            element "Fila" {
                shape Pipe
            }
            element "Banco de Dados" {
                shape Cylinder
            }
        }
    }
}