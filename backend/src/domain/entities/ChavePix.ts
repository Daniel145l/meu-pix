import { randomUUID } from "node:crypto";

export type TipoChavePix = "CPF" | "EMAIL" | "TELEFONE" | "ALEATORIA";

export class ChavePix {
  constructor(
    public readonly valor: string,
    public readonly tipo: TipoChavePix,
    public readonly contaId: string
  ) {}

  static criar(tipo: string, valor: string | undefined, contaId: string): ChavePix {
    switch (tipo) {
      case "CPF": {
        const cpf = (valor ?? "").replace(/\D/g, "");
        if (!cpfValido(cpf)) throw new Error("CPF inválido");
        return new ChavePix(cpf, "CPF", contaId);
      }
      case "EMAIL": {
        const email = (valor ?? "").trim().toLowerCase();
        if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new Error("E-mail inválido");
        return new ChavePix(email, "EMAIL", contaId);
      }
      case "TELEFONE": {
        const telefone = (valor ?? "").replace(/[\s()-]/g, "");
        if (!/^\+55\d{10,11}$/.test(telefone)) {
          throw new Error("Telefone inválido: use o formato +55DDNNNNNNNNN");
        }
        return new ChavePix(telefone, "TELEFONE", contaId);
      }
      case "ALEATORIA":
        return new ChavePix(randomUUID(), "ALEATORIA", contaId);
      default:
        throw new Error("Tipo de chave inválido: use CPF, EMAIL, TELEFONE ou ALEATORIA");
    }
  }
}

function cpfValido(cpf: string): boolean {
  if (!/^\d{11}$/.test(cpf) || /^(\d)\1{10}$/.test(cpf)) return false;

  const digitos = cpf.split("").map(Number);
  const digitoVerificador = (quantidade: number) => {
    let soma = 0;
    for (let i = 0; i < quantidade; i++) soma += (digitos[i] ?? 0) * (quantidade + 1 - i);
    const resto = (soma * 10) % 11;
    return resto === 10 ? 0 : resto;
  };

  return digitoVerificador(9) === digitos[9] && digitoVerificador(10) === digitos[10];
}
