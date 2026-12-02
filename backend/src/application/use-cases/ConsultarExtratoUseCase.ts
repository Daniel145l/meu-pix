import type { ContaRepository } from "../ports/out/ContaRepository";
import type { TransacaoRepository } from "../ports/out/TransacaoRepository";

export interface Movimentacao {
  transacaoId: string;
  tipo: "ENVIADO" | "RECEBIDO";
  valor: number;
  contraparteId: string;
  dataHora: string;
}

export class ContaNaoEncontradaError extends Error {
  constructor() {
    super("Conta não encontrada");
  }
}

export class ConsultarExtratoUseCase {
  constructor(
    private readonly contaRepository: ContaRepository,
    private readonly transacaoRepository: TransacaoRepository
  ) {}

  async executar(contaId: string) {
    const conta = await this.contaRepository.buscarPorId(contaId);
    if (!conta) {
      throw new ContaNaoEncontradaError();
    }

    const transacoes = await this.transacaoRepository.listarPorConta(conta.id);
    const movimentacoes = transacoes.map<Movimentacao>((transacao) => {
      const enviada = transacao.origemId === conta.id;
      return {
        transacaoId: transacao.id,
        tipo: enviada ? "ENVIADO" : "RECEBIDO",
        valor: transacao.valor,
        contraparteId: enviada ? transacao.destinoId : transacao.origemId,
        dataHora: transacao.dataHora,
      };
    });

    return {
      contaId: conta.id,
      titular: conta.titular,
      saldo: conta.saldo,
      movimentacoes,
    };
  }
}
