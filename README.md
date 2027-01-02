# O Último Sinal

Jogo narrativo de suspense e sobrevivência em 3D, Android primeiro, feito em **Godot 4.3** (GL Compatibility).

## O que funciona
- Menu: Continuar (com salvamento válido), Novo jogo, Configurações (volume, câmera, gráficos altos/leves) e Créditos.
- Abertura cinematográfica de cerca de 1 minuto, com botão **Pular**: sonho em vários planos (água com reflexo, porta, Helena) e despertar na cama. Vozes provisórias sintetizadas, legendas, trilha e efeitos originais.
- Erick e Helena com rosto, piscar, boca sincronizada, cabelo com balanço e roupas.
- Apartamento: quarto, sala, cozinha e banheiro com colisões, texturas PBR, sombras de contato, feixes de luz e poeira; chaves e porta de saída.
- Salvamento automático versionado e pausa.

## Controles (celular)
- Lado esquerdo: analógico (empurrar até o fim corre).
- Lado direito: arrastar para girar a câmera.
- INTERAGIR e pausa.
- PC: W A S D, E e Esc.

## Testes
```
godot --headless --editor --path . --quit
godot --headless --path . --fixed-fps 60 -s tests/smoke_test.gd
```
`tests/screenshot.gd` gera capturas para revisão visual (precisa de renderização).

## Exportar para Android
Predefinição "Android" (arm64) em `export_presets.cfg`. Requer modelos de exportação 4.3, Android SDK e uma chave de assinatura.

## Pendente
- **Teste em celular real** (desempenho, toque, tamanho da interface).
- Rostos provisórios: falta foto de referência para Erick; a aparência de Helena não foi definida.
- Dublagem definitiva (as vozes atuais são sintéticas).
- Limites da GL Compatibility no Godot 4.3: sem iluminação volumétrica real, SSAO ou reflexos de tela.
- Documentos e pistas, Vale das Cinzas, carro e personagens secundários: sem especificação.
- Móveis ainda são formas geométricas arredondadas, não modelos detalhados.

## Gerar recursos
`tools/build_characters.py`, `tools/build_textures.py` e `tools/build_audio.py`.

## Créditos de terceiros
Corpos e expressões: MakeHuman (CC0). Vozes provisórias: Kokoro (Apache 2.0). Motor: Godot Engine (MIT).
