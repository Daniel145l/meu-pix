import { ContaRepository } from "../../../application/ports/out/ContaRepository";
import { ChavePix } from "../../../domain/entities/ChavePix";
import { Conta } from "../../../domain/entities/Contas";

export class InMemoryContaRepository implements ContaRepository {
  private contas = new Map<string, Conta>();

  constructor(private readonly chavesPix = new Map<string, ChavePix>()) {
    //!para testes
    const conta1 = new Conta("conta-1", "Ana Silva", 1000);
    const conta2 = new Conta("conta-2", "Carlos Souza", 250);

    this.contas.set(conta1.id, conta1);
    this.contas.set(conta2.id, conta2);
    this.chavesPix.set("ana@email.com", new ChavePix("ana@email.com", "EMAIL", conta1.id));
    this.chavesPix.set("carlos@email.com", new ChavePix("carlos@email.com", "EMAIL", conta2.id));
  }

  async buscarPorId(id: string): Promise<Conta | null> {
    return this.contas.get(id) ?? null;
  }

  async buscarPorChavePix(chave: string): Promise<Conta | null> {
    const contaId = this.chavesPix.get(chave)?.contaId;
    if (!contaId) return null;
    return this.buscarPorId(contaId);
  }

  async salvar(conta: Conta): Promise<void> {
    this.contas.set(conta.id, conta);
  }
}
