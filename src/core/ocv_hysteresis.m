function H = ocv_hysteresis(soc_ch, ocv_ch, soc_dis, ocv_dis)
%OCV_HYSTERESIS The OCV hysteresis of a cell: charge minus discharge GITT OCV, at the charge samples.
%   H = OCV_HYSTERESIS(SOC_CH, OCV_CH, SOC_DIS, OCV_DIS)
%
%   SOC_CH   vector, fraction, in run order or in any other; the SOC of the
%            samples of the charge GITT OCV of one cell
%   OCV_CH   vector, V; the charge GITT OCV at each element of SOC_CH
%   SOC_DIS  vector, fraction, in run order or in any other; the SOC of the
%            samples of the discharge GITT OCV of the same cell
%   OCV_DIS  vector, V; the discharge GITT OCV at each element of SOC_DIS
%   H        struct with fields
%     soc         SOC_CH as a column: the SOC at which each value is taken
%     mV          the hysteresis at each of those samples [mV], a column

    if ~(isvector(soc_ch) && isvector(ocv_ch) && numel(soc_ch) == numel(ocv_ch) && ...
         isvector(soc_dis) && isvector(ocv_dis) && numel(soc_dis) == numel(ocv_dis))
        error('ocv_hysteresis:size', ...
              'The SOC and the OCV of each direction must be vectors of one length.');
    end
    if min(soc_ch) < min(soc_dis) || max(soc_ch) > max(soc_dis)
        error('ocv_hysteresis:range', ...
              ['The charge samples run from %.6g to %.6g, outside the SOC range ' ...
               'of the discharge samples, %.6g to %.6g.'], ...
              min(soc_ch), max(soc_ch), min(soc_dis), max(soc_dis));
    end

    soc = soc_ch(:);
    [sd, order] = sort(soc_dis(:));
    od = ocv_dis(:);
    od = od(order);

    mV = 1e3*(ocv_ch(:) - interp1(sd, od, soc, 'linear'));

    H = struct('soc', soc, 'mV', mV);
end
