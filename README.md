# O Último Sinal — protótipo Android (Godot 4)

Primeiro bloco jogável: apartamento inicial de Erick, câmera em terceira pessoa, movimentação por botões na tela, coleta das chaves e interação com a porta.

## Abrir
1. Instale Godot 4.3 ou superior.
2. Importe este repositório como projeto existente.
3. Abra `project.godot` e execute `scenes/main.tscn`.

## Estado atual
Este é um **graybox funcional em desenvolvimento**: cenário e personagem usam formas 3D primitivas para validar escala, colisão, câmera e fluxo de interação. Ainda não contém o modelo final de Erick, animações, arte final, áudio ou exportação Android assinada.

## Controles
- Botões direcionais na tela: movimentação.
- INTERAGIR: pegar as chaves ou abrir a porta.
- No editor/PC, o script também aceita as ações `move_left/right/forward/back` quando configuradas no Input Map.

## Próximos passos
- Validar abertura e execução no Godot.
- Ajustar câmera e colisões após teste.
- Adicionar modelos, animações, áudio e sequência de saída para o carro.
- Configurar exportação Android e gerar APK somente após validação.
