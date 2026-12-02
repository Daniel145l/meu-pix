import type { TransacaoRepository } from "../../../application/ports/out/TransacaoRepository";
import type { Transacao } from "../../../domain/entities/Transacao";

export class InMemoryTransacaoRepository implements TransacaoRepository {
  private readonly transacoes: Transacao[] = [];

  async registrar(transacao: Transacao): Promise<void> {
    this.transacoes.push(transacao);
  }

  async listarPorConta(contaId: string): Promise<Transacao[]> {
    return this.transacoes.filter(
      (transacao) => transacao.origemId === contaId || transacao.destinoId === contaId
    );
  }
}
