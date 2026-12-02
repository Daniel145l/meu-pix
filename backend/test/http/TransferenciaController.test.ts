import assert from "node:assert/strict";
import { test } from "node:test";
import type { Request, Response } from "express";
import { TransferenciaController } from "../../src/adapters/in/http/TransferenciaController";

async function enviarPedido(body: unknown) {
  const executar = async () => assert.fail("O caso de uso não deve receber este pedido");
  const controller = new TransferenciaController({ executar });
  const resposta = { status: 0, corpo: undefined as unknown };
  const res = {
    status(codigo: number) {
      resposta.status = codigo;
      return this;
    },
    json(corpo: unknown) {
      resposta.corpo = corpo;
      return this;
    },
  } as unknown as Response;

  await controller.criar({ body } as Request, res);
  return resposta;
}

test("campos obrigatórios ausentes ou em branco retornam 400", async () => {
  for (const body of [undefined, { contaOrigemId: "conta-1" }, { contaOrigemId: " ", chaveDestino: "chave" }]) {
    assert.deepEqual(await enviarPedido(body), {
      status: 400,
      corpo: { erro: "contaOrigemId e chaveDestino são obrigatórios" },
    });
  }
});

test("valor ausente ou não numérico retorna 400", async () => {
  for (const valor of [undefined, null, "abc", " ", "Infinity", true, [100], {}]) {
    assert.deepEqual(await enviarPedido({ contaOrigemId: "conta-1", chaveDestino: "chave", valor }), {
      status: 400,
      corpo: { erro: "valor precisa ser um número" },
    });
  }
});

test("valor zero ou negativo retorna 400", async () => {
  for (const valor of [0, -10]) {
    assert.deepEqual(await enviarPedido({ contaOrigemId: "conta-1", chaveDestino: "chave", valor }), {
      status: 400,
      corpo: { erro: "O valor da transferência precisa ser maior que 0" },
    });
  }
});
