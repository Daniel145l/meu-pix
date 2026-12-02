import { test } from "node:test";
import assert from "node:assert/strict";
import { CadastrarChavePixUseCase } from "../../src/application/use-cases/CadastrarChavePixUseCase";
import { ChavePix } from "../../src/domain/entities/ChavePix";
import { InMemoryChavePixRepository } from "../../src/adapters/out/memory/InMemoryChavePixRepository";
import { InMemoryContaRepository } from "../../src/adapters/out/memory/InMemoryContaRepository";
import { SimuladorSpiGateway } from "../../src/adapters/out/spi/SimuladorSpiGateway";
import { ChavePixCadastradaEvent, EventPublisher } from "../../src/application/ports/out/EventPublisher";

class EventPublisherFalso implements EventPublisher {
  chavesCadastradas: ChavePixCadastradaEvent[] = [];
  async publicarPixTransferido() {}
  async publicarPixRecebido() {}
  async publicarChavePixCadastrada(evento: ChavePixCadastradaEvent) { this.chavesCadastradas.push(evento); }
}

function montar() {
  const chavesPix = new Map<string, ChavePix>();
  const contas = new InMemoryContaRepository(chavesPix);
  const chaves = new InMemoryChavePixRepository(chavesPix);
  const eventos = new EventPublisherFalso();
  const useCase = new CadastrarChavePixUseCase(contas, chaves, new SimuladorSpiGateway(), eventos);
  return { contas, eventos, useCase };
}

test("cadastra a chave, publica o evento e a chave passa a receber PIX", async () => {
  const { contas, eventos, useCase } = montar();

  const resultado = await useCase.executar({ contaId: "conta-2", tipo: "CPF", valor: "529.982.247-25" });

  assert.deepEqual(resultado, { chave: "52998224725", tipo: "CPF", contaId: "conta-2" });
  assert.equal(eventos.chavesCadastradas.length, 1);
  assert.equal((await contas.buscarPorChavePix("52998224725"))?.id, "conta-2");
});

test("chave já cadastrada no Meu Pix é recusada", async () => {
  const { useCase } = montar();
  await assert.rejects(
    useCase.executar({ contaId: "conta-1", tipo: "EMAIL", valor: "carlos@email.com" }),
    /já cadastrada no Meu Pix/
  );
});

test("chave registrada em outra instituição (DICT) é recusada", async () => {
  const { eventos, useCase } = montar();
  await assert.rejects(
    useCase.executar({ contaId: "conta-1", tipo: "EMAIL", valor: "maria@outrobanco.com" }),
    /outra instituição/
  );
  assert.equal(eventos.chavesCadastradas.length, 0);
});

test("conta inexistente é recusada", async () => {
  const { useCase } = montar();
  await assert.rejects(useCase.executar({ contaId: "conta-x", tipo: "ALEATORIA" }), /Conta não encontrada/);
});

test("uma conta tem no máximo 5 chaves", async () => {
  const { useCase } = montar();
  for (let i = 0; i < 4; i++) {
    await useCase.executar({ contaId: "conta-1", tipo: "ALEATORIA" });
  }
  await assert.rejects(useCase.executar({ contaId: "conta-1", tipo: "ALEATORIA" }), /Limite de 5/);
});
