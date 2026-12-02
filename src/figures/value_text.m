function t = value_text(ax, units, pos, str, fs, col, varargin)
%VALUE_TEXT A text of the method overview figure that prints a number.
%
%   T = VALUE_TEXT(AX, UNITS, POS, STR, FS, COL)
%   T = VALUE_TEXT(AX, UNITS, POS, STR, FS, COL, NAME, VALUE, ...)
%
%   AX           axes
%   UNITS        'data' or 'normalized', the units of POS
%   POS          position of the text in AX, in UNITS
%   STR          string, under the latex interpreter
%   FS           font size
%   COL          colour
%   NAME, VALUE  further name-value pairs of TEXT
%   T            the text object

t = text(ax, pos(1), pos(2), str, 'Units', units, 'Interpreter', 'latex', ...
         'FontSize', fs, 'Color', col, varargin{:});
end
