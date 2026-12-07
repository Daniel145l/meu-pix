import assert from "node:assert/strict";
import { test } from "node:test";
import { InMemoryContaRepository } from "../../src/adapters/out/memory/InMemoryContaRepository";
import { InMemoryTransacaoRepository } from "../../src/adapters/out/memory/InMemoryTransacaoRepository";
import type { EventPublisher } from "../../src/application/ports/out/EventPublisher";
import {
  ContaNaoEncontradaError,
  ConsultarExtratoUseCase,
} from "../../src/application/use-cases/ConsultarExtratoUseCase";
import { RealizarTransferenciaPixUseCase } from "../../src/application/use-cases/RealizarTransferenciaPixUseCase";

const eventosIgnorados: EventPublisher = {
  publicarPixTransferido: async () => {},
  publicarPixRecebido: async () => {},
  publicarChavePixCadastrada: async () => {},
};

test("a mesma transferência aparece como enviada na origem e recebida no destino", async () => {
  const contas = new InMemoryContaRepository();
  const transacoes = new InMemoryTransacaoRepository();
  const transferir = new RealizarTransferenciaPixUseCase(contas, eventosIgnorados, transacoes);
  const extrato = new ConsultarExtratoUseCase(contas, transacoes);

  const { transacaoId } = await transferir.executar({
    contaOrigemId: "conta-1",
    chaveDestino: "carlos@email.com",
    valor: 100,
  });

  const doCarlos = await extrato.executar("conta-2");
  const daAna = await extrato.executar("conta-1");
  const dataHora = doCarlos.movimentacoes[0]?.dataHora;
  assert.ok(dataHora);
  assert.equal(doCarlos.saldo, 350);
  assert.deepEqual(doCarlos.movimentacoes, [{
    transacaoId,
    tipo: "RECEBIDO",
    valor: 100,
    contraparteId: "conta-1",
    dataHora,
  }]);
  assert.equal(daAna.saldo, 900);
  assert.deepEqual(daAna.movimentacoes, [{
    transacaoId,
    tipo: "ENVIADO",
    valor: 100,
    contraparteId: "conta-2",
    dataHora,
  }]);
});

test("conta recém-iniciada tem saldo e extrato vazio", async () => {
  const extrato = new ConsultarExtratoUseCase(
    new InMemoryContaRepository(),
    new InMemoryTransacaoRepository()
  );

  assert.deepEqual(await extrato.executar("conta-2"), {
    contaId: "conta-2",
    titular: "Carlos Souza",
    saldo: 250,
    movimentacoes: [],
  });
});

test("conta inexistente gera erro de conta não encontrada", async () => {
  const extrato = new ConsultarExtratoUseCase(
    new InMemoryContaRepository(),
    new InMemoryTransacaoRepository()
  );

  await assert.rejects(extrato.executar("conta-x"), {
    constructor: ContaNaoEncontradaError,
    message: "Conta não encontrada",
  });
});
