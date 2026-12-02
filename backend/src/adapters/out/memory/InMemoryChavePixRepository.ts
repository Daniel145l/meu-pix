import { ChavePixRepository } from "../../../application/ports/out/ChavePixRepository";
import { ChavePix } from "../../../domain/entities/ChavePix";

export class InMemoryChavePixRepository implements ChavePixRepository {
  // Mesmo Map usado pelo InMemoryContaRepository: a chave cadastrada aqui
  // passa a ser encontrada por buscarPorChavePix na transferência.
  constructor(private readonly chavesPix: Map<string, ChavePix>) {}

  async buscarPorValor(valor: string): Promise<ChavePix | null> {
    return this.chavesPix.get(valor) ?? null;
  }

  async listarPorConta(contaId: string): Promise<ChavePix[]> {
    return [...this.chavesPix.values()].filter((chave) => chave.contaId === contaId);
  }

  async salvar(chave: ChavePix): Promise<void> {
    this.chavesPix.set(chave.valor, chave);
  }
}
