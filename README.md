# Chapa Plana 2D — Método dos Elementos Finitos

Projeto em MATLAB/Octave para análise estática linear de uma chapa retangular em **Estado Plano de Tensões**, utilizando elementos triangulares lineares (CST) em três discretizações (**3**, **4** e **8** elementos), para cálculo dos deslocamentos nodais e das tensões em cada elemento ($\sigma_x$, $\sigma_y$ e $\tau_{xy}$).

Atividade desenvolvida para a disciplina **Introdução ao Método dos Elementos Finitos** (UFJF).

## Problema

A chapa é engastada em toda a borda esquerda ($x = 0$), submetida a uma carga distribuída horizontal $q$ para a direita em toda a borda direita ($x = L$) e a uma força concentrada vertical $F$ para baixo no ponto médio da borda superior $(L/2, H)$:

![Esquema da chapa](saida/chapa.png)

## Parâmetros

| Parâmetro | Valor | Descrição |
| :--- | :--- | :--- |
| $L$ | `6 m` | Comprimento da chapa |
| $H$ | `3 m` | Altura da chapa |
| $q$ | `2 kN/m` | Carga distribuída na borda direita ($+x$) |
| $F$ | `2 kN` | Força concentrada em $(L/2, H)$ ($-y$) |
| $E$ | `200 GPa` (`200e6 kN/m²`) | Módulo de elasticidade (aço estrutural) |
| $\nu$ | `0,3` | Coeficiente de Poisson |
| $t$ | `1 m` | Espessura unitária (Estado Plano de Tensões) |

## Como rodar

### Com Docker Compose (recomendado)

Executa sem precisar instalar MATLAB ou Octave localmente:

```bash
docker compose up --build
```

*(Nas execuções seguintes, basta `docker compose up`.)*

O container imprime no terminal as tabelas de deslocamentos nodais e tensões por elemento e salva as imagens em `saida/` (`deformada_<N>_elementos.png` e `tensoes_<N>_elementos.png`).

- Para trocar entre **3**, **4** ou **8** elementos, altere o valor de `nel_malha` no início de `chapa_main.m` e execute `docker compose up` novamente.
- Para abrir o console interativo do Octave dentro do container (opcional):
  ```bash
  docker compose run --rm octave
  ```

### Com MATLAB ou GNU Octave local

No console do MATLAB ou Octave aberto na pasta do projeto, execute:

```matlab
chapa_main
plot_chapa
```
