import { Request, Response } from "express";
import { CadastrarChavePixUseCase } from "../../../application/use-cases/CadastrarChavePixUseCase";
import { ListarChavesPixUseCase } from "../../../application/use-cases/ListarChavesPixUseCase";

export class ChavePixController {
  constructor(
    private readonly cadastrarChavePixUseCase: CadastrarChavePixUseCase,
    private readonly listarChavesPixUseCase: ListarChavesPixUseCase
  ) {}

  async cadastrar(req: Request, res: Response): Promise<Response> {
    const { tipo, valor } = req.body ?? {};

    if (typeof tipo !== "string") {
      return res.status(400).json({ erro: "tipo é obrigatório" });
    }

    try {
      const resultado = await this.cadastrarChavePixUseCase.executar({
        contaId: String(req.params.contaId),
        tipo,
        ...(typeof valor === "string" ? { valor } : {}),
      });
      return res.status(201).json(resultado);
    } catch (error) {
      const mensagem = error instanceof Error ? error.message : "Erro inesperado.";
      return res.status(400).json({ erro: mensagem });
    }
  }

  async listar(req: Request, res: Response): Promise<Response> {
    try {
      const chaves = await this.listarChavesPixUseCase.executar(String(req.params.contaId));
      return res.status(200).json(chaves);
    } catch (error) {
      const mensagem = error instanceof Error ? error.message : "Erro inesperado.";
      return res.status(404).json({ erro: mensagem });
    }
  }
}
