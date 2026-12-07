import type { Transacao } from "../../../domain/entities/Transacao";

export interface TransacaoRepository {
  registrar(transacao: Transacao): Promise<void>;
  listarPorConta(contaId: string): Promise<Transacao[]>;
}
