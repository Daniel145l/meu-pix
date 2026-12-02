import assert from "node:assert/strict";
import { test } from "node:test";
import { Conta } from "../../src/domain/entities/Contas";

test("debitar reduz o saldo e permite usar o saldo inteiro", () => {
  const conta = new Conta("c1", "Ana", 100);
  conta.debitar(40);
  assert.equal(conta.saldo, 60);
  conta.debitar(60);
  assert.equal(conta.saldo, 0);
});

test("debitar mais que o saldo é recusado e mantém o saldo", () => {
  const conta = new Conta("c1", "Ana", 100);
  assert.throws(() => conta.debitar(150), /Saldo insuficiente/);
  assert.equal(conta.saldo, 100);
});

test("débito e crédito recusam valores não positivos ou não finitos", () => {
  const conta = new Conta("c1", "Ana", 100);
  for (const valor of [0, -5, NaN, Infinity]) {
    assert.throws(() => conta.debitar(valor), /maior que 0/);
    assert.throws(() => conta.creditar(valor), /maior que 0/);
  }
  assert.equal(conta.saldo, 100);
});

test("creditar aumenta o saldo", () => {
  const conta = new Conta("c1", "Ana", 100);
  conta.creditar(25);
  assert.equal(conta.saldo, 125);
});
