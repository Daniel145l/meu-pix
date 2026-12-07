import type { Request, Response } from "express";
import {
  ContaNaoEncontradaError,
  ConsultarExtratoUseCase,
} from "../../../application/use-cases/ConsultarExtratoUseCase";

export class ContaController {
  constructor(private readonly consultarExtratoUseCase: ConsultarExtratoUseCase) {}

  async extrato(req: Request<{ contaId: string }>, res: Response): Promise<Response> {
    try {
      const resultado = await this.consultarExtratoUseCase.executar(req.params.contaId);
      return res.status(200).json(resultado);
    } catch (error) {
      if (error instanceof ContaNaoEncontradaError) {
        return res.status(404).json({ erro: error.message });
      }
      throw error;
    }
  }
}
