import { ChavePixRepository } from "../ports/out/ChavePixRepository";
import { ContaRepository } from "../ports/out/ContaRepository";

export class ListarChavesPixUseCase {
  constructor(
    private readonly contaRepository: ContaRepository,
    private readonly chavePixRepository: ChavePixRepository
  ) {}

  async executar(contaId: string) {
    const conta = await this.contaRepository.buscarPorId(contaId);
    if (!conta) {
      throw new Error("Conta não encontrada");
    }

    const chaves = await this.chavePixRepository.listarPorConta(conta.id);
    return chaves.map((chave) => ({ chave: chave.valor, tipo: chave.tipo }));
  }
}
