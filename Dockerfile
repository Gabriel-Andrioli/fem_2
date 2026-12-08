FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    LIBGL_ALWAYS_SOFTWARE=1

RUN apt-get update && apt-get install -y --no-install-recommends \
    octave \
    gnuplot-nox \
    xvfb \
    xauth \
    libgl1-mesa-dri \
    fonts-dejavu-core \
    fonts-freefont-otf \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /work

RUN cat <<'EOF' > /usr/local/bin/rodar-chapa
#!/bin/sh
set -e
mkdir -p /work/saida
xvfb-run -a octave --no-gui --eval "
  toolkits = available_graphics_toolkits();
  if any(strcmp(toolkits, 'qt'))
    graphics_toolkit('qt');
  else
    graphics_toolkit('gnuplot');
  end
  set(0, 'DefaultFigureVisible', 'off');
  chapa_main;
  plot_chapa;
  f1 = findobj('Type', 'figure', 'Name', 'Chapa 2D - Deformada');
  f2 = findobj('Type', 'figure', 'Name', 'Chapa 2D - Tensões');
  arq1 = sprintf('saida/deformada_%d_elementos.png', nel);
  arq2 = sprintf('saida/tensoes_%d_elementos.png', nel);
  if ~isempty(f1)
    set(f1(1), 'Position', [100, 100, 900, 520], 'PaperPositionMode', 'auto');
    print(f1(1), arq1, '-dpng', '-r150');
    fprintf('Grafico salvo em: %s\n', arq1);
  end
  if ~isempty(f2)
    axs = findobj(f2(1), 'Type', 'axes', '-not', 'Tag', 'Colorbar');
    for ia = 1:numel(axs)
      set(axs(ia), 'XLim', [-0.2, 6.2], 'YLim', [-0.2, 3.2]);
    end
    txts = findobj(f2(1), 'Type', 'text');
    set(txts, 'FontSize', 7);
    set(f2(1), 'Position', [50, 50, 1800, 360], 'PaperPositionMode', 'auto');
    print(f2(1), arq2, '-dpng', '-r150');
    fprintf('Grafico salvo em: %s\n', arq2);
  end
"
EOF
RUN sed -i 's/\r$//' /usr/local/bin/rodar-chapa && chmod +x /usr/local/bin/rodar-chapa

CMD ["rodar-chapa"]
