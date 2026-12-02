import { randomUUID } from "node:crypto";
import { Transacao } from "../../domain/entities/Transacao";
import type { ContaRepository } from "../ports/out/ContaRepository";
import type { EventPublisher } from "../ports/out/EventPublisher";
import type { TransacaoRepository } from "../ports/out/TransacaoRepository";

export interface RealizarTransferenciaInput {
  contaOrigemId: string;
  chaveDestino: string;
  valor: number;
}

export class RealizarTransferenciaPixUseCase {
  constructor (
    private readonly contaRepository: ContaRepository,
    private readonly eventPublisher: EventPublisher,
    private readonly transacaoRepository: TransacaoRepository
  ) {}

  async executar(input: RealizarTransferenciaInput) {
    const contaOrigem = await this.contaRepository.buscarPorId(input.contaOrigemId);
    if(!contaOrigem) {
      throw new Error("Conta não encontrada")
    }

    const contaDestino = await this.contaRepository.buscarPorChavePix(input.chaveDestino)
    if(!contaDestino) {
      throw new Error("Conta destino não encontrada")
    }

    if(contaOrigem.id === contaDestino.id) {
      throw new Error("Não é possível transferências para uma mesma conta")
    }

    contaOrigem.debitar(input.valor);
    contaDestino.creditar(input.valor);

    await this.contaRepository.salvar(contaOrigem);
    await this.contaRepository.salvar(contaDestino);

    const transacao = new Transacao(
      randomUUID(),
      contaOrigem.id,
      contaDestino.id,
      input.chaveDestino,
      input.valor,
      new Date().toISOString()
    );
    await this.transacaoRepository.registrar(transacao);

    await this.eventPublisher.publicarPixTransferido({
      origemId: contaOrigem.id,
      destinoId: contaDestino.id,
      chaveDestino: input.chaveDestino,
      valor: input.valor,
      dataHora: transacao.dataHora,
    });

    await this.eventPublisher.publicarPixRecebido({
      destinoId: contaDestino.id,
      origemId: contaOrigem.id,
      valor: input.valor,
      dataHora: transacao.dataHora,
    });

    return {
      status: "CONCLUIDA",
      transacaoId: transacao.id,
      origemId: contaOrigem.id,
      destinoId: contaDestino.id,
      valor: input.valor,
      saldoOrigemAtual: contaOrigem.saldo,
    };
  }
}
