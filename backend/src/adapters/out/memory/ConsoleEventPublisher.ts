import {
  ChavePixCadastradaEvent,
  EventPublisher,
  PixRecebidoEvent,
  PixTransferidoEvent,
} from "../../../application/ports/out/EventPublisher";

// Simula o RabbitMQ registrando os eventos no console.
export class ConsoleEventPublisher implements EventPublisher {
  async publicarPixTransferido(evento: PixTransferidoEvent): Promise<void> {
    console.log("[EVENTO PUBLICADO - PixTransferido]:", JSON.stringify(evento));
  }

  async publicarPixRecebido(evento: PixRecebidoEvent): Promise<void> {
    console.log("[EVENTO PUBLICADO - PixRecebido]:", JSON.stringify(evento));
  }

  async publicarChavePixCadastrada(evento: ChavePixCadastradaEvent): Promise<void> {
    console.log("[EVENTO PUBLICADO - ChavePixCadastrada]:", JSON.stringify(evento));
  }
}
