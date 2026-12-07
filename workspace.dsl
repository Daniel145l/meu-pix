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


        # Classes e interfaces das visões de código, definidas como elementos
        # personalizados para que o Structurizr desenhe o nível 4 diretamente.
        codigoMain = element "main.ts" "Módulo" "Middleware express.json() e rotas" "CodigoModulo"
        codigoTransferenciaController = element "TransferenciaController" "Classe" "+criar(req: Request, res: Response) Promise<Response>\nPOST /pix/transferencias" "CodigoClasse"
        codigoContaController = element "ContaController" "Classe" "+extrato(req: Request, res: Response) Promise<Response>\nGET /contas/:contaId/extrato" "CodigoClasse"
        codigoChavePixController = element "ChavePixController" "Classe" "+cadastrar(req: Request, res: Response) Promise<Response>\n+listar(req: Request, res: Response) Promise<Response>\nPOST /contas/:contaId/chaves-pix\nGET /contas/:contaId/chaves-pix" "CodigoClasse,CodigoDescricaoMedia"
        codigoRealizarTransferenciaPixUseCase = element "RealizarTransferenciaPixUseCase" "Classe" "+executar(input: RealizarTransferenciaInput)\nPIX entre contas do Meu Pix.\nRegistra a transação antes de publicar os eventos." "CodigoClasse,CodigoDescricaoMedia"
        codigoConsultarExtratoUseCase = element "ConsultarExtratoUseCase" "Classe" "+executar(contaId: string)" "CodigoClasse"
        codigoCadastrarChavePixUseCase = element "CadastrarChavePixUseCase" "Classe" "+executar(input: CadastrarChavePixInput)\nLimite de cinco chaves por conta.\nRecusa o cadastro se o DICT simulado indicar que a chave pertence a outra instituição." "CodigoClasse,CodigoDescricaoMedia"
        codigoListarChavesPixUseCase = element "ListarChavesPixUseCase" "Classe" "+executar(contaId: string)" "CodigoClasse"
        codigoRealizarTransferenciaInput = element "RealizarTransferenciaInput" "Interface" "+string contaOrigemId\n+string chaveDestino\n+number valor" "CodigoInterface"
        codigoConta = element "Conta" "Classe" "+number saldo\n+debitar(valor: number) void\n+creditar(valor: number) void\n+string id" "CodigoClasse,CodigoDescricaoMedia"
        codigoContaRepository = element "ContaRepository" "Interface" "+buscarPorId(id: string) Promise<Conta | null>\n+buscarPorChavePix(chave: string) Promise<Conta | null>\n+salvar(conta: Conta) Promise<void>" "CodigoInterface,CodigoDescricaoMedia"
        codigoTransacaoRepository = element "TransacaoRepository" "Interface" "+registrar(transacao: Transacao) Promise<void>\n+listarPorConta(contaId: string) Promise<Transacao[]>" "CodigoInterface"
        codigoEventPublisher = element "EventPublisher" "Interface" "+publicarPixTransferido(evento: PixTransferidoEvent) Promise<void>\n+publicarPixRecebido(evento: PixRecebidoEvent) Promise<void>\n+publicarChavePixCadastrada(evento: ChavePixCadastradaEvent) Promise<void>" "CodigoInterface,CodigoDescricaoMedia"
        codigoTransacao = element "Transacao" "Classe" "+string id\n+string origemId\n+string destinoId\n+string chaveDestino\n+number valor\n+string dataHora" "CodigoClasse,CodigoDescricaoMedia"
        codigoInMemoryContaRepository = element "InMemoryContaRepository" "Classe" "-Map contas\n-Map chavesPix" "CodigoClasse"
        codigoInMemoryChavePixRepository = element "InMemoryChavePixRepository" "Classe" "-Map chavesPix\nmain.ts injeta o mesmo Map de chaves\nnos repositórios de contas e de chaves." "CodigoClasse"
        codigoInMemoryTransacaoRepository = element "InMemoryTransacaoRepository" "Classe" "-Transacao[] transacoes\nO extrato usa as transações de origem e destino." "CodigoClasse"
        codigoChavePixRepository = element "ChavePixRepository" "Interface" "+buscarPorValor(valor: string) Promise<ChavePix | null>\n+listarPorConta(contaId: string) Promise<ChavePix[]>\n+salvar(chave: ChavePix) Promise<void>" "CodigoInterface,CodigoDescricaoMedia"
        codigoChavePix = element "ChavePix" "Classe" "+string valor\n+TipoChavePix tipo\n+string contaId\n+criar(tipo: string, valor: string | undefined, contaId: string) ChavePix [estático]\nTipos aceitos: CPF, e-mail, telefone e aleatória." "CodigoClasse,CodigoDescricaoMedia"
        codigoCadastrarChavePixInput = element "CadastrarChavePixInput" "Interface" "+string contaId\n+string tipo\n+string valor?" "CodigoInterface"
        codigoSpiGateway = element "SpiGateway" "Interface" "+consultarChave(chave: string) Promise<ChaveEmOutraInstituicao | null>" "CodigoInterface"
        codigoChaveEmOutraInstituicao = element "ChaveEmOutraInstituicao" "Interface" "+string chave\n+string instituicao" "CodigoInterface"
        codigoSimuladorSpiGateway = element "SimuladorSpiGateway" "Classe" "-Map chavesDeOutrasInstituicoes\nAdaptador injetado em main.ts.\nConsulta um mapa em memória que simula o DICT." "CodigoClasse"
        codigoConsoleEventPublisher = element "ConsoleEventPublisher" "Classe" "Adaptador injetado em main.ts.\nRegistra os eventos no console." "CodigoClasse"
        codigoPixTransferidoEvent = element "PixTransferidoEvent" "Interface" "+string origemId\n+string destinoId\n+string chaveDestino\n+number valor\n+string dataHora" "CodigoInterface,CodigoDescricaoMedia"
        codigoPixRecebidoEvent = element "PixRecebidoEvent" "Interface" "+string destinoId\n+string origemId\n+number valor\n+string dataHora" "CodigoInterface,CodigoDescricaoMedia"
        codigoChavePixCadastradaEvent = element "ChavePixCadastradaEvent" "Interface" "+string contaId\n+string chave\n+string tipo\n+string dataHora" "CodigoInterface,CodigoDescricaoMedia"
        codigoRabbitMqEventPublisher = element "RabbitMqEventPublisher" "Classe proposta" "Adaptador proposto para publicar eventos no RabbitMQ via AMQP." "CodigoProposta"

        # As tags das relações delimitam em qual visão cada seta aparece.
        codigoMain -> codigoTransferenciaController "chama criar" "" "CodigoDependencia,Codigo_API_REST"
        codigoMain -> codigoContaController "chama extrato" "" "CodigoDependencia,Codigo_API_REST"
        codigoMain -> codigoChavePixController "chama cadastrar e listar" "" "CodigoDependencia,Codigo_API_REST"
        codigoTransferenciaController -> codigoRealizarTransferenciaPixUseCase "chama executar" "" "CodigoDependencia,Codigo_API_REST"
        codigoContaController -> codigoConsultarExtratoUseCase "chama executar" "" "CodigoDependencia,Codigo_API_REST"
        codigoChavePixController -> codigoCadastrarChavePixUseCase "chama ao cadastrar" "" "CodigoDependencia,Codigo_API_REST"
        codigoChavePixController -> codigoListarChavesPixUseCase "chama ao listar" "" "CodigoDependencia,Codigo_API_REST"
        codigoRealizarTransferenciaPixUseCase -> codigoRealizarTransferenciaInput "recebe" "" "CodigoDependencia,Codigo_Transferencias_PIX"
        codigoRealizarTransferenciaPixUseCase -> codigoConta "debita e credita" "" "CodigoDependencia,Codigo_Transferencias_PIX"
        codigoRealizarTransferenciaPixUseCase -> codigoContaRepository "busca e salva contas locais" "" "CodigoDependencia,Codigo_Transferencias_PIX"
        codigoRealizarTransferenciaPixUseCase -> codigoTransacao "cria" "" "CodigoDependencia,Codigo_Transferencias_PIX"
        codigoRealizarTransferenciaPixUseCase -> codigoTransacaoRepository "registra a transação" "" "CodigoDependencia,Codigo_Transferencias_PIX"
        codigoRealizarTransferenciaPixUseCase -> codigoEventPublisher "publica envio e recebimento" "" "CodigoDependencia,Codigo_Transferencias_PIX"
        codigoInMemoryContaRepository -> codigoContaRepository "implementa" "" "CodigoImplementacao,Codigo_Persistencia"
        codigoInMemoryChavePixRepository -> codigoChavePixRepository "implementa" "" "CodigoImplementacao,Codigo_Persistencia"
        codigoInMemoryTransacaoRepository -> codigoTransacaoRepository "implementa" "" "CodigoImplementacao,Codigo_Persistencia"
        codigoInMemoryContaRepository -> codigoConta "indexa por ID" "" "CodigoAssociacao,Codigo_Persistencia"
        codigoInMemoryContaRepository -> codigoChavePix "usa contaId para localizar o destino" "" "CodigoDependencia,Codigo_Persistencia"
        codigoInMemoryChavePixRepository -> codigoChavePix "indexa por valor" "" "CodigoAssociacao,Codigo_Persistencia"
        codigoInMemoryTransacaoRepository -> codigoTransacao "registra e lista por conta" "" "CodigoAssociacao,Codigo_Persistencia"
        codigoCadastrarChavePixUseCase -> codigoCadastrarChavePixInput "recebe" "" "CodigoDependencia,Codigo_Chaves_PIX"
        codigoCadastrarChavePixUseCase -> codigoContaRepository "verifica a conta" "" "CodigoDependencia,Codigo_Chaves_PIX"
        codigoListarChavesPixUseCase -> codigoContaRepository "verifica a conta" "" "CodigoDependencia,Codigo_Chaves_PIX"
        codigoCadastrarChavePixUseCase -> codigoChavePix "cria e valida o formato" "" "CodigoDependencia,Codigo_Chaves_PIX"
        codigoCadastrarChavePixUseCase -> codigoChavePixRepository "verifica limite e duplicidade local e salva" "" "CodigoDependencia,Codigo_Chaves_PIX"
        codigoListarChavesPixUseCase -> codigoChavePixRepository "lista por conta" "" "CodigoDependencia,Codigo_Chaves_PIX"
        codigoCadastrarChavePixUseCase -> codigoSpiGateway "consulta duplicidade externa" "" "CodigoDependencia,Codigo_Chaves_PIX"
        codigoCadastrarChavePixUseCase -> codigoEventPublisher "publica após salvar" "" "CodigoDependencia,Codigo_Chaves_PIX"
        codigoCadastrarChavePixUseCase -> codigoSpiGateway "consulta a chave antes de salvar" "" "CodigoDependencia,Codigo_Integracao_DICT"
        codigoSimuladorSpiGateway -> codigoSpiGateway "implementa" "" "CodigoImplementacao,Codigo_Integracao_DICT"
        codigoSpiGateway -> codigoChaveEmOutraInstituicao "retorna quando encontra a chave" "" "CodigoDependencia,Codigo_Integracao_DICT"
        codigoRealizarTransferenciaPixUseCase -> codigoEventPublisher "publica eventos de envio e recebimento" "" "CodigoDependencia,Codigo_Publicacao_Eventos"
        codigoCadastrarChavePixUseCase -> codigoEventPublisher "publica evento de cadastro" "" "CodigoDependencia,Codigo_Publicacao_Eventos"
        codigoConsoleEventPublisher -> codigoEventPublisher "implementa no protótipo" "" "CodigoImplementacao,Codigo_Publicacao_Eventos"
        codigoRabbitMqEventPublisher -> codigoEventPublisher "implementação proposta" "" "CodigoImplementacao,Codigo_Publicacao_Eventos"
        codigoEventPublisher -> codigoPixTransferidoEvent "recebe" "" "CodigoDependencia,Codigo_Publicacao_Eventos"
        codigoEventPublisher -> codigoPixRecebidoEvent "recebe" "" "CodigoDependencia,Codigo_Publicacao_Eventos"
        codigoEventPublisher -> codigoChavePixCadastradaEvent "recebe" "" "CodigoDependencia,Codigo_Publicacao_Eventos"
    }

    views {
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

        custom "Codigo_API_REST" "Nível 4 — API REST" {
            description "Rotas Express e ligação dos controllers aos casos de uso do protótipo."
            include codigoMain codigoTransferenciaController codigoContaController
            include codigoChavePixController codigoRealizarTransferenciaPixUseCase codigoConsultarExtratoUseCase
            include codigoCadastrarChavePixUseCase codigoListarChavesPixUseCase
            exclude "relationship.tag!=Codigo_API_REST"
            autoLayout tb 175 105
        }

        custom "Codigo_Transferencias_PIX" "Nível 4 — Gerenciamento de Transferências PIX" {
            description "Transferência local, regras de saldo, registro e dependências do caso de uso."
            include codigoRealizarTransferenciaPixUseCase codigoRealizarTransferenciaInput codigoConta
            include codigoContaRepository codigoTransacaoRepository codigoEventPublisher
            include codigoTransacao
            exclude "relationship.tag!=Codigo_Transferencias_PIX"
            autoLayout tb 175 105
        }

        custom "Codigo_Persistencia" "Nível 4 — Persistência" {
            description "Contratos e implementações em memória para contas, chaves e transações."
            include codigoInMemoryContaRepository codigoInMemoryChavePixRepository codigoInMemoryTransacaoRepository
            include codigoContaRepository codigoChavePixRepository codigoTransacaoRepository
            include codigoConta codigoChavePix codigoTransacao
            exclude "relationship.tag!=Codigo_Persistencia"
            autoLayout tb 175 105
        }

        custom "Codigo_Chaves_PIX" "Nível 4 — Gerenciamento de Chaves PIX" {
            description "Casos de uso de cadastro e listagem, entidade ChavePix e portas usadas pelo protótipo."
            include codigoCadastrarChavePixUseCase codigoCadastrarChavePixInput codigoListarChavesPixUseCase
            include codigoChavePix codigoContaRepository codigoChavePixRepository
            include codigoSpiGateway codigoEventPublisher
            exclude "relationship.tag!=Codigo_Chaves_PIX"
            autoLayout tb 175 105
        }

        custom "Codigo_Integracao_DICT" "Nível 4 — Integração com o DICT simulado" {
            description "Porta SpiGateway e adaptador em memória consultado durante o cadastro de chaves."
            include codigoSpiGateway codigoChaveEmOutraInstituicao codigoSimuladorSpiGateway
            include codigoCadastrarChavePixUseCase
            exclude "relationship.tag!=Codigo_Integracao_DICT"
            autoLayout tb 175 105
        }

        custom "Codigo_Publicacao_Eventos" "Nível 4 — Publicação de Eventos" {
            description "Contrato de publicação, eventos do protótipo, adaptador de console e proposta de integração com RabbitMQ."
            include codigoEventPublisher codigoConsoleEventPublisher codigoPixTransferidoEvent
            include codigoPixRecebidoEvent codigoChavePixCadastradaEvent codigoRabbitMqEventPublisher
            include codigoRealizarTransferenciaPixUseCase codigoCadastrarChavePixUseCase
            exclude "relationship.tag!=Codigo_Publicacao_Eventos"
            autoLayout tb 175 105
        }

        styles {
            element "CodigoClasse" {
                background #e1edfb
                color #172c49
                width 520
                height 185
                fontSize 22
            }
            element "CodigoModulo" {
                background #e7ebf2
                color #172c49
                width 520
                height 185
                fontSize 22
            }
            element "CodigoInterface" {
                background #e1f3f0
                color #143b39
                width 520
                height 185
                fontSize 22
            }
            element "CodigoProposta" {
                background #fff0d5
                color #59310b
                width 520
                height 185
                fontSize 22
                border dashed
            }
            element "CodigoDescricaoMedia" {
                height 235
            }
            element "CodigoDescricaoLonga" {
                height 315
            }
            relationship "CodigoDependencia" {
                style dashed
            }
            relationship "CodigoImplementacao" {
                style dashed
                color #537e78
            }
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