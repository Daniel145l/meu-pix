export interface PixTransferidoEvent {
  origemId: string;
  destinoId: string;
  chaveDestino: string;
  valor: number;
  dataHora: string;
}

export interface PixRecebidoEvent {
  destinoId: string;
  origemId: string;
  valor: number;
  dataHora: string;
}

export interface ChavePixCadastradaEvent {
  contaId: string;
  chave: string;
  tipo: string;
  dataHora: string;
}

export interface EventPublisher {
  publicarPixTransferido(evento: PixTransferidoEvent): Promise<void>;
  publicarPixRecebido(evento: PixRecebidoEvent): Promise<void>;
  publicarChavePixCadastrada(evento: ChavePixCadastradaEvent): Promise<void>;
}
