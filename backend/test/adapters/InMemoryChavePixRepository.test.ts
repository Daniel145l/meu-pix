import { test } from "node:test";
import assert from "node:assert/strict";
import { ChavePix } from "../../src/domain/entities/ChavePix";
import { InMemoryChavePixRepository } from "../../src/adapters/out/memory/InMemoryChavePixRepository";
import { InMemoryContaRepository } from "../../src/adapters/out/memory/InMemoryContaRepository";

test("chave salva fica visível para a busca de conta por chave", async () => {
  const chavesPix = new Map<string, ChavePix>();
  const contas = new InMemoryContaRepository(chavesPix);
  const chaves = new InMemoryChavePixRepository(chavesPix);

  await chaves.salvar(new ChavePix("+5585999990000", "TELEFONE", "conta-2"));

  assert.equal((await contas.buscarPorChavePix("+5585999990000"))?.id, "conta-2");
  assert.deepEqual(
    (await chaves.listarPorConta("conta-2")).map((chave) => chave.valor),
    ["carlos@email.com", "+5585999990000"]
  );
});
