import express from "express";
import { ContaController } from "./adapters/in/http/ContaController";
import { TransferenciaController } from "./adapters/in/http/TransferenciaController";
import { ConsoleEventPublisher } from "./adapters/out/memory/ConsoleEventPublisher";
import { InMemoryContaRepository } from "./adapters/out/memory/InMemoryContaRepository";
import { InMemoryTransacaoRepository } from "./adapters/out/memory/InMemoryTransacaoRepository";
import { ConsultarExtratoUseCase } from "./application/use-cases/ConsultarExtratoUseCase";
import { RealizarTransferenciaPixUseCase } from "./application/use-cases/RealizarTransferenciaPixUseCase";

const app = express();
app.use(express.json());

// Composição das dependências (Arquitetura Hexagonal)
const contaRepository = new InMemoryContaRepository();
const eventPublisher = new ConsoleEventPublisher();
const transacaoRepository = new InMemoryTransacaoRepository();
const realizarTransferenciaUseCase = new RealizarTransferenciaPixUseCase(
  contaRepository,
  eventPublisher,
  transacaoRepository
);
const transferenciaController = new TransferenciaController(realizarTransferenciaUseCase);
const consultarExtratoUseCase = new ConsultarExtratoUseCase(contaRepository, transacaoRepository);
const contaController = new ContaController(consultarExtratoUseCase);

app.post("/pix/transferencias", (req, res) => transferenciaController.criar(req, res));
app.get("/contas/:contaId/extrato", (req, res) => contaController.extrato(req, res));

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`Servidor Meu Pix rodando em http://localhost:${PORT}`);
});
