function v = lawShift(D, M)
%LAWSHIFT  Parameter shift of a time-driven mechanism from its damage state.
%
%   v = lawShift(D, L.pbti)
%
%   v = (D + D0)^(1/n) - D0^(1/n), with n = M.n and D0 = M.D0 (0 if absent).
%   D0 = R_anchor * t0 is the damage that the anchor condition accumulates in the
%   offset time t0 [A48]. At a constant stress with rate R this gives
%   v = (R*(t + t0'))^(1/n) - (R*t0')^(1/n) with t0' = D0/R: the shift starts
%   linearly from zero, and for t >> t0' it follows t^(1/n). Without the offset
%   (D0 = 0) the law t^(1/n) has an infinite initial rate.
if isfield(M, 'D0'), D0 = M.D0; else, D0 = 0; end
v = (D + D0).^(1 / M.n) - D0.^(1 / M.n);
end
