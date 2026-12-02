function branch_labels(ax, values, yl, labels, x)
%BRANCH_LABELS Name each branch at the median of the values plotted for it.
%
%   BRANCH_LABELS(AX, VALUES, YL, LABELS, X)
%
%   AX      axes
%   VALUES  VALUES{b}: every value the axes plots for branch b
%   YL      limits of the values
%   LABELS  LABELS{b}: TeX string naming branch b
%   X       abscissa of the labels

    for b = 1:numel(values)
        vb = values{b}(:);
        vb = vb(vb >= yl(1) & vb <= yl(2));
        if isempty(vb), continue; end
        text(ax, x, median(vb), labels{b}, 'Interpreter','tex', 'FontSize',16, ...
             'FontWeight','bold', 'BackgroundColor','w', 'Margin',1, ...
             'VerticalAlignment','middle');
    end
end
