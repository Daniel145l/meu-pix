import assert from "node:assert/strict";
import { test } from "node:test";
import { InMemoryContaRepository } from "../../src/adapters/out/memory/InMemoryContaRepository";
import type {
  EventPublisher,
  PixRecebidoEvent,
  PixTransferidoEvent,
} from "../../src/application/ports/out/EventPublisher";
import { RealizarTransferenciaPixUseCase } from "../../src/application/use-cases/RealizarTransferenciaPixUseCase";

class EventPublisherFalso implements EventPublisher {
  readonly transferidos: PixTransferidoEvent[] = [];
  readonly recebidos: PixRecebidoEvent[] = [];

  async publicarPixTransferido(evento: PixTransferidoEvent): Promise<void> {
    this.transferidos.push(evento);
  }

  async publicarPixRecebido(evento: PixRecebidoEvent): Promise<void> {
    this.recebidos.push(evento);
  }

  async publicarChavePixCadastrada(): Promise<void> {}
}

function montar() {
  const contas = new InMemoryContaRepository();
  const eventos = new EventPublisherFalso();
  const useCase = new RealizarTransferenciaPixUseCase(contas, eventos);
  return { contas, eventos, useCase };
}

test("transferência atualiza os saldos e publica os eventos de envio e recebimento", async () => {
  const { contas, eventos, useCase } = montar();

  const resultado = await useCase.executar({
    contaOrigemId: "conta-1",
    chaveDestino: "carlos@email.com",
    valor: 100,
  });

  assert.equal(resultado.status, "CONCLUIDA");
  assert.equal(resultado.saldoOrigemAtual, 900);
  assert.equal((await contas.buscarPorId("conta-2"))?.saldo, 350);
  const dataHora = eventos.transferidos[0]?.dataHora;
  assert.ok(dataHora);
  assert.deepEqual(eventos.transferidos, [{
    origemId: "conta-1",
    destinoId: "conta-2",
    chaveDestino: "carlos@email.com",
    valor: 100,
    dataHora,
  }]);
  assert.deepEqual(eventos.recebidos, [{
    origemId: "conta-1",
    destinoId: "conta-2",
    valor: 100,
    dataHora,
  }]);
});

test("saldo insuficiente mantém os saldos e não publica eventos", async () => {
  const { contas, eventos, useCase } = montar();

  await assert.rejects(
    useCase.executar({ contaOrigemId: "conta-2", chaveDestino: "ana@email.com", valor: 999 }),
    /Saldo insuficiente/
  );

  assert.equal((await contas.buscarPorId("conta-2"))?.saldo, 250);
  assert.equal((await contas.buscarPorId("conta-1"))?.saldo, 1000);
  assert.deepEqual(eventos.transferidos, []);
  assert.deepEqual(eventos.recebidos, []);
});
