import cors from "cors";
import express from "express";
import { ChavePixController } from "./adapters/in/http/ChavePixController";
import { ContaController } from "./adapters/in/http/ContaController";
import { TransferenciaController } from "./adapters/in/http/TransferenciaController";
import { ConsoleEventPublisher } from "./adapters/out/memory/ConsoleEventPublisher";
import { InMemoryChavePixRepository } from "./adapters/out/memory/InMemoryChavePixRepository";
import { InMemoryContaRepository } from "./adapters/out/memory/InMemoryContaRepository";
import { InMemoryTransacaoRepository } from "./adapters/out/memory/InMemoryTransacaoRepository";
import { SimuladorSpiGateway } from "./adapters/out/spi/SimuladorSpiGateway";
import { CadastrarChavePixUseCase } from "./application/use-cases/CadastrarChavePixUseCase";
import { ConsultarExtratoUseCase } from "./application/use-cases/ConsultarExtratoUseCase";
import { ListarChavesPixUseCase } from "./application/use-cases/ListarChavesPixUseCase";
import { RealizarTransferenciaPixUseCase } from "./application/use-cases/RealizarTransferenciaPixUseCase";
import { ChavePix } from "./domain/entities/ChavePix";

const app = express();
app.use(cors());
app.use(express.json());

// Composição das dependências (Arquitetura Hexagonal)
const chavesPix = new Map<string, ChavePix>();
const contaRepository = new InMemoryContaRepository(chavesPix);
const chavePixRepository = new InMemoryChavePixRepository(chavesPix);
const transacaoRepository = new InMemoryTransacaoRepository();
const spiGateway = new SimuladorSpiGateway();
const eventPublisher = new ConsoleEventPublisher();

// Transferência e recebimento (Pessoa 1)
const realizarTransferenciaUseCase = new RealizarTransferenciaPixUseCase(
  contaRepository,
  eventPublisher,
  transacaoRepository
);
const transferenciaController = new TransferenciaController(realizarTransferenciaUseCase);
const consultarExtratoUseCase = new ConsultarExtratoUseCase(contaRepository, transacaoRepository);
const contaController = new ContaController(consultarExtratoUseCase);

// Cadastro de chave PIX (Pessoa 2)
const chavePixController = new ChavePixController(
  new CadastrarChavePixUseCase(contaRepository, chavePixRepository, spiGateway, eventPublisher),
  new ListarChavesPixUseCase(contaRepository, chavePixRepository)
);

app.post("/pix/transferencias", (req, res) => transferenciaController.criar(req, res));
app.get("/contas/:contaId/extrato", (req, res) => contaController.extrato(req, res));
app.post("/contas/:contaId/chaves-pix", (req, res) => chavePixController.cadastrar(req, res));
app.get("/contas/:contaId/chaves-pix", (req, res) => chavePixController.listar(req, res));

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`Servidor Meu Pix rodando em http://localhost:${PORT}`);
});
