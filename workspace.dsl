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
                pixTransfer -> accountQueries "Solicita atualização do saldo e do extrato após confirmação do Core"
                notificationQueries -> httpClient "Solicita notificações recentes e comprovantes"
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
        # Relações entre pessoas, componentes e containers
        # ---------------------------------------------------------------
        usuario -> meuPix.webapp.accountQueries "Consulta saldo e extrato"
        usuario -> meuPix.webapp.pixKeys "Gerencia as chaves PIX da conta"
        usuario -> meuPix.webapp.pixTransfer "Inicia e confirma a transferência PIX"
        usuario -> meuPix.webapp.notificationQueries "Consulta notificações e comprovantes"
        meuPix.webapp.httpClient -> meuPix.coreBackend.restApi "Envia consultas e operações à API REST" "JSON / HTTPS"

        meuPix.broker -> meuPix.notificationWorker.eventConsumption "Entrega eventos de domínio" "AMQP"
        meuPix.notificationWorker.notificationStorage -> meuPix.database "Armazena notificações e comprovantes" "SQL / TCP"
        meuPix.notificationWorker.notificationDelivery -> amazonSes "Solicita o envio de e-mails transacionais" "HTTPS / API AWS"
        amazonSes -> usuario "Entrega e-mails de notificação" "E-mail"

        meuPix.coreBackend.persistence -> meuPix.database "Lê e grava dados do sistema" "SQL / TCP"
        meuPix.coreBackend.spiDictIntegration -> spi "Consulta chaves no DICT e envia ordens ao SPI" "JSON / HTTPS"
        meuPix.coreBackend.eventManagement -> meuPix.broker "Publica eventos de domínio" "AMQP"

        # ---------------------------------------------------------------
        # Relações — nível de Contexto
        # ---------------------------------------------------------------
        usuario -> meuPix "Consulta saldo/extrato, gerencia chaves PIX e realiza transferências"
        meuPix -> usuario "Disponibiliza informações e notificações sobre as operações"
        meuPix -> spi "Consulta chaves no DICT e envia ordens PIX ao SPI"
        meuPix -> amazonSes "Utiliza o serviço de envio de e-mails transacionais"

        # ---------------------------------------------------------------
        # Relações — nível de Container
        # ---------------------------------------------------------------
        usuario -> meuPix.webapp "Acessa pelo navegador" "HTTPS"
        meuPix.webapp -> meuPix.coreBackend "Faz chamadas à API para saldo, extrato, chaves, transferências, notificações e comprovantes" "JSON / HTTPS (REST)"
        meuPix.coreBackend -> meuPix.database "Consulta e registra dados de contas, chaves e transações" "SQL / TCP"
        meuPix.coreBackend -> meuPix.broker "Publica eventos de domínio após as operações" "AMQP (assíncrono)"
        meuPix.coreBackend -> spi "Consulta chaves no DICT e solicita liquidação ao SPI" "JSON / HTTPS"
        meuPix.notificationWorker -> meuPix.broker "Consome eventos de domínio" "AMQP (assíncrono)"
        meuPix.notificationWorker -> meuPix.database "Registra notificações e comprovantes" "SQL / TCP"
        meuPix.notificationWorker -> amazonSes "Solicita o envio de e-mails" "HTTPS / API AWS"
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
                            -RealizarTransferenciaPixUseCase realizarTransferenciaPixUseCase
                            +criar(req: Request, res: Response) Promise~Response~
                        }
                    }

                    class RealizarTransferenciaPixUseCase {
                        +executar(input: RealizarTransferenciaInput)
                    }

                    Main ..> TransferenciaController : instancia e chama criar
                    TransferenciaController ..> RealizarTransferenciaPixUseCase : chama executar
                    note for Main "POST /pix/transferencias<br/>Middleware express.json()"
            """
            title "Nível 4 — API REST"
            description "Rota Express e controlador de transferência no protótipo."
        }

        image meuPix.coreBackend.pixTransferManagement "Codigo_Transferencias_PIX" {
            mermaid """
                classDiagram
                    direction TB

                    namespace Gerenciamento_de_Transferencias_PIX {
                        class RealizarTransferenciaPixUseCase {
                            -ContaRepository contaRepository
                            -EventPublisher eventPublisher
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
                        +string id
                        -number _saldo
                        +number saldo
                        +debitar(valor: number) void
                        +creditar(valor: number) void
                    }

                    class ContaRepository {
                        <<interface>>
                        +buscarPorId(id: string) Promise~Conta | null~
                        +buscarPorChavePix(chave: string) Promise~Conta | null~
                        +salvar(conta: Conta) Promise~void~
                    }

                    class EventPublisher {
                        <<interface>>
                        +publicarPixTransferido(evento: PixTransferidoEvent) Promise~void~
                    }

                    RealizarTransferenciaPixUseCase ..> RealizarTransferenciaInput : recebe
                    RealizarTransferenciaPixUseCase ..> Conta : debita e credita
                    RealizarTransferenciaPixUseCase ..> ContaRepository : busca e salva contas
                    RealizarTransferenciaPixUseCase ..> EventPublisher : publica evento
            """
            title "Nível 4 — Gerenciamento de Transferências PIX"
            description "Caso de uso de transferência local, entidade de domínio e portas de saída."
        }

        image meuPix.coreBackend.persistence "Codigo_Persistencia" {
            mermaid """
                classDiagram
                    direction TB

                    namespace Persistencia {
                        class InMemoryContaRepository {
                            -Map contas
                            -Map chavesPix
                            +buscarPorId(id: string) Promise~Conta | null~
                            +buscarPorChavePix(chave: string) Promise~Conta | null~
                            +salvar(conta: Conta) Promise~void~
                        }
                    }

                    class ContaRepository {
                        <<interface>>
                        +buscarPorId(id: string) Promise~Conta | null~
                        +buscarPorChavePix(chave: string) Promise~Conta | null~
                        +salvar(conta: Conta) Promise~void~
                    }

                    class Conta {
                        +string id
                        +number saldo
                    }

                    InMemoryContaRepository ..|> ContaRepository : implementa
                    InMemoryContaRepository --> Conta : indexa por ID
                    ContaRepository ..> Conta : consulta e salva
            """
            title "Nível 4 — Persistência"
            description "Adaptador em memória e sua relação com o contrato da aplicação e a entidade Conta."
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
