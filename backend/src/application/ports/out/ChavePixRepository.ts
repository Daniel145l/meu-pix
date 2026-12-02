import { ChavePix } from "../../../domain/entities/ChavePix";

export interface ChavePixRepository {
  buscarPorValor(valor: string): Promise<ChavePix | null>;
  listarPorConta(contaId: string): Promise<ChavePix[]>;
  salvar(chave: ChavePix): Promise<void>;
}
