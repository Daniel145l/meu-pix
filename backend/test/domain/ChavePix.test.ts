import { test } from "node:test";
import assert from "node:assert/strict";
import { ChavePix } from "../../src/domain/entities/ChavePix";

test("CPF válido é aceito e guardado só com dígitos", () => {
  const chave = ChavePix.criar("CPF", "529.982.247-25", "conta-1");
  assert.equal(chave.valor, "52998224725");
  assert.equal(chave.tipo, "CPF");
});

test("CPF com dígito verificador errado é recusado", () => {
  assert.throws(() => ChavePix.criar("CPF", "529.982.247-26", "conta-1"), /CPF inválido/);
  assert.throws(() => ChavePix.criar("CPF", "111.111.111-11", "conta-1"), /CPF inválido/);
});

test("e-mail é normalizado para minúsculas", () => {
  assert.equal(ChavePix.criar("EMAIL", " Ana.Nova@Email.com ", "conta-1").valor, "ana.nova@email.com");
  assert.throws(() => ChavePix.criar("EMAIL", "sem-arroba", "conta-1"), /E-mail inválido/);
});

test("telefone exige +55 com DDD", () => {
  assert.equal(ChavePix.criar("TELEFONE", "+55 (85) 99999-0000", "conta-1").valor, "+5585999990000");
  assert.throws(() => ChavePix.criar("TELEFONE", "85999990000", "conta-1"), /Telefone inválido/);
});

test("chave aleatória é gerada pelo sistema", () => {
  const chave = ChavePix.criar("ALEATORIA", undefined, "conta-1");
  assert.match(chave.valor, /^[0-9a-f-]{36}$/);
});

test("tipo desconhecido é recusado", () => {
  assert.throws(() => ChavePix.criar("PIX", "x", "conta-1"), /Tipo de chave inválido/);
});
