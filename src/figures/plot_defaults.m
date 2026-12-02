function cleanup = plot_defaults()
%PLOT_DEFAULTS Pin the graphics state that figure output depends on.
%
%   CLEANUP = PLOT_DEFAULTS()
%
%   CLEANUP  onCleanup object
%
%       cleanup = plot_defaults();   %#ok<NASGU>  restored when it leaves scope

    saved = get(groot, 'default');
    cleanup = onCleanup(@() restore(saved));
    remove_all();

    pinned = { ...
        'defaultFigureUnits',                 'pixels'                    % factory
        'DefaultFigureWindowStyle',           'normal'                    % not factory; avoids the docked/Position defect
        'defaultFigurePosition',              [440 378 560 420]           % not factory
        'defaultTextInterpreter',             'tex'                       % factory
        'defaultAxesTickLabelInterpreter',    'tex'                       % factory
        'defaultLegendInterpreter',           'tex'                       % factory
        'defaultAxesFontName',                'Helvetica'                 % factory
        'defaultAxesBox',                     'on'                        % not factory
        'defaultAxesTickDir',                 'in'                        % factory
        'defaultAxesXMinorTick',              'off'                       % factory
        'defaultAxesYMinorTick',              'off'                       % factory
        'defaultAxesNextPlot',                'replace'                   % factory
        'defaultLineLineWidth',               0.5                         % factory
        'defaultLineMarkerSize',              6                           % factory
        'defaultAxesColorOrder',              get(groot, 'factoryAxesColorOrder')  % factory, by construction
        'defaultAxesLineWidth',               0.75                        % not factory: the line width of the frame of every axes, pt
        'defaultAxesFontSize',                12                          % not factory: the font size of the tick labels, pt
        'defaultAxesLabelFontSizeMultiplier', 14/12                       % not factory: the axis labels, relative to the tick labels
        'defaultAxesTitleFontSizeMultiplier', 15/12                       % not factory: the titles, relative to the tick labels
        'defaultAxesXLimitMethod',            'tight'                     % not factory
        'defaultAxesTickDirMode',             'manual'                    % not factory: the tick direction stays as pinned when the view changes
        'defaultTextFontSize',                13                          % not factory: the font size of text objects and annotations, pt
        'defaultLegendFontSize',              13                          % not factory: the font size of the legend entries, pt
        'defaultLegendBox',                   'off'                       % not factory
        };

    names = pinned(:, 1);
    for k = 1:numel(names)
        set(groot, names{k}, pinned{k, 2});
    end
end

function remove_all()
% Removes every root default the session has set.
    current = fieldnames(get(groot, 'default'));
    for k = 1:numel(current)
        set(groot, current{k}, 'remove');
    end
end

function restore(saved)
% Makes the root defaults exactly the struct SAVED, a result of get(groot, 'default').
    remove_all();
    names = fieldnames(saved);
    for k = 1:numel(names)
        set(groot, names{k}, saved.(names{k}));
    end
end
