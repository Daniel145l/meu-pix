import type { Request, Response } from "express";
import { RealizarTransferenciaPixUseCase } from "../../../application/use-cases/RealizarTransferenciaPixUseCase";

export class TransferenciaController {
  constructor(
    private readonly realizarTransferenciaPixUseCase: Pick<RealizarTransferenciaPixUseCase, "executar">
  ) {}

  async criar(req: Request, res: Response): Promise<Response> {
    const { contaOrigemId, chaveDestino, valor } = req.body ?? {};

    if (!textoPreenchido(contaOrigemId) || !textoPreenchido(chaveDestino)) {
      return res.status(400).json({ erro: "contaOrigemId e chaveDestino são obrigatórios" });
    }

    if (typeof valor !== "number" && !textoPreenchido(valor)) {
      return res.status(400).json({ erro: "valor precisa ser um número" });
    }

    const valorNumerico = Number(valor);
    if (!Number.isFinite(valorNumerico)) {
      return res.status(400).json({ erro: "valor precisa ser um número" });
    }

    if (valorNumerico <= 0) {
      return res.status(400).json({ erro: "O valor da transferência precisa ser maior que 0" });
    }

    try {
      const resultado = await this.realizarTransferenciaPixUseCase.executar({
        contaOrigemId,
        chaveDestino,
        valor: valorNumerico,
      });

      return res.status(201).json(resultado);
    } catch (error) {
      const mensagem = error instanceof Error ? error.message : "Erro inesperado.";
      return res.status(400).json({ erro: mensagem });
    }
  }
}

function textoPreenchido(valor: unknown): valor is string {
  return typeof valor === "string" && valor.trim() !== "";
}
