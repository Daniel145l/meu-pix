export interface ChaveEmOutraInstituicao {
  chave: string;
  instituicao: string;
}

export interface SpiGateway {
  // DICT: diz se a chave já pertence a uma conta de outra instituição.
  consultarChave(chave: string): Promise<ChaveEmOutraInstituicao | null>;
}
