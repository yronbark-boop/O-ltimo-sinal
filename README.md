# O Último Sinal

Jogo narrativo de suspense e sobrevivência em 3D, Android primeiro, feito em **Godot 4.3** (GL Compatibility).

## O que funciona
- Menu principal: Continuar (só com salvamento válido), Novo jogo (confirma antes de substituir), Configurações e Créditos.
- Abertura: sonho com Helena (legendado), despertar na cama de Erick.
- Erick em terceira pessoa: corpo contínuo com esqueleto, roupa preta, animação de caminhada e corrida.
- Apartamento: quarto, sala, cozinha e banheiro com colisões; chaves no criado-mudo; porta de saída.
- Salvamento automático versionado e pausa.
- Sons sintetizados: ambiente, passos, chaves, porta e porta trancada.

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
- Rosto de Erick: provisório; falta uma foto de referência.
- Vozes de Erick e Helena (os caminhos em `audio/dialogue/` já são aceitos).
- Modelo de Helena: no sonho é só uma silhueta.
- Documentos e pistas: o conteúdo ainda não foi definido.
- Vale das Cinzas e o carro: sem mapa nem especificação; depois da porta não há mais jogo.
- Personagens secundários: não criados.
- Apartamento: mobília ainda é feita de formas simples.

## Créditos de terceiros
Corpo base do personagem: MakeHuman (CC0). Motor: Godot Engine (MIT).
