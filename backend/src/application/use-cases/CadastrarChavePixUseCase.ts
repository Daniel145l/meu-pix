import { ChavePix } from "../../domain/entities/ChavePix";
import { ChavePixRepository } from "../ports/out/ChavePixRepository";
import { ContaRepository } from "../ports/out/ContaRepository";
import { EventPublisher } from "../ports/out/EventPublisher";
import { SpiGateway } from "../ports/out/SpiGateway";

export interface CadastrarChavePixInput {
  contaId: string;
  tipo: string;
  valor?: string;
}

const LIMITE_DE_CHAVES_POR_CONTA = 5;

export class CadastrarChavePixUseCase {
  constructor(
    private readonly contaRepository: ContaRepository,
    private readonly chavePixRepository: ChavePixRepository,
    private readonly spiGateway: SpiGateway,
    private readonly eventPublisher: EventPublisher
  ) {}

  async executar(input: CadastrarChavePixInput) {
    const conta = await this.contaRepository.buscarPorId(input.contaId);
    if (!conta) {
      throw new Error("Conta não encontrada");
    }

    const chave = ChavePix.criar(input.tipo, input.valor, conta.id);

    const chavesDaConta = await this.chavePixRepository.listarPorConta(conta.id);
    if (chavesDaConta.length >= LIMITE_DE_CHAVES_POR_CONTA) {
      throw new Error(`Limite de ${LIMITE_DE_CHAVES_POR_CONTA} chaves por conta atingido`);
    }

    if (await this.chavePixRepository.buscarPorValor(chave.valor)) {
      throw new Error("Chave PIX já cadastrada no Meu Pix");
    }

    const emOutraInstituicao = await this.spiGateway.consultarChave(chave.valor);
    if (emOutraInstituicao) {
      throw new Error(`Chave PIX já registrada em outra instituição: ${emOutraInstituicao.instituicao}`);
    }

    await this.chavePixRepository.salvar(chave);

    await this.eventPublisher.publicarChavePixCadastrada({
      contaId: conta.id,
      chave: chave.valor,
      tipo: chave.tipo,
      dataHora: new Date().toISOString(),
    });

    return { chave: chave.valor, tipo: chave.tipo, contaId: conta.id };
  }
}
