export class Transacao {
  constructor(
    public readonly id: string,
    public readonly origemId: string,
    public readonly destinoId: string,
    public readonly chaveDestino: string,
    public readonly valor: number,
    public readonly dataHora: string
  ) {}
}
