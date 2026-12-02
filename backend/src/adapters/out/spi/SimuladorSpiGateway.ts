import { ChaveEmOutraInstituicao, SpiGateway } from "../../../application/ports/out/SpiGateway";

// Simula o DICT do BACEN (ADR-005). As chaves abaixo "pertencem" a outros bancos
// e servem para demonstrar o cenário de chave já registrada fora do Meu Pix.
export class SimuladorSpiGateway implements SpiGateway {
  private chavesDeOutrasInstituicoes = new Map<string, string>([
    ["maria@outrobanco.com", "Banco Exemplo S.A."],
    ["+5585988887777", "Banco Exemplo S.A."],
  ]);

  async consultarChave(chave: string): Promise<ChaveEmOutraInstituicao | null> {
    const instituicao = this.chavesDeOutrasInstituicoes.get(chave);
    return instituicao ? { chave, instituicao } : null;
  }
}
