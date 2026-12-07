%% Stationary-Target Range-Doppler Processing -- PMCW and FMCW (MATLAB)
%
% REVISION (corrections):
%   1. PMCW alignment check (ALIGN_TO_BG): the transmitter leakage lies
%      between two samples, so the live software sync sometimes placed it in
%      range bins (299, 0) instead of (0, 1), i.e. the frame was shifted by
%      one 5 m range bin relative to the empty-scene background (bg_power).
%      Every PMCW frame is now circularly shifted (by -2..+2 samples) so that
%      its leakage matches the background before any processing. Affected
%      captures: 1 target, 15 m and 7 m (all frames), 8 m and 6 m (some).
%   2. CFAR region (CFAR_REGION): 'live' (default) runs the CA-CFAR on the
%      same region as the live radars -- the 256 central velocity bins and,
%      for PMCW, the first 120 range bins with the last 12 bins placed in
%      front of bin 1 (FMCW: all range bins) -- so the training windows no
%      longer wrap between 0 m and 400 m or between -100 and +100 m/s.
%      'display' gives the previous behaviour (CFAR inside the plot window).
%   3. PLOT_MODE 'none' and PRINT_SUMMARY: print the zero-velocity
%      detections of every frame (useful for checking the results).
%
% Processes the 21 April two-target separation captures (PMCW and FMCW:
% empty scene, one target at 45 m, and two targets 15, 10, 9, 8, 7, 6 and
% 5 m apart) and reproduces the radar's static-detection view: every frame
% compared against the empty-scene background (bg_power) that the radar
% saved inside each capture.
%
% Run this script from the Offline_code folder. It reads the captures from
% ../data/PMCW_data and ../data/FMCW_data.
%
% Every file is detected automatically:
%   PMCW -- has tx_code:     matched filter -> window -> Doppler FFT
%   FMCW -- has signal_freq: range FFT along each chirp -> window ->
%           Doppler FFT (beat frequency - 100 kHz offset -> range)
%
% Each plot is titled with the file name it came from.
%
% BG_SOURCE = 'file' (default): compare against the file's own bg_power,
% exactly as the live radar did in static_detect mode:
%   - MTI off, Hann window (PMCW: across pulses; FMCW: along each chirp
%     AND across chirps -- checked against the saved FMCW backgrounds,
%     which match this chain to within ~0.1 dB)
%   - each displayed frame = power averaged over the last BG_AVG_FRAMES
%     frames (radar: avg_frames = 4)
%   - BG_MODE 'ratio_db': 10*log10(power / background), clipped to
%     [diff_min_db, diff_max_db] = [-5, 30] dB ("Change vs empty scene")
%     BG_MODE 'subtract': log10(max(power - background, 0))
% BG_SOURCE = 'none': plain RD map, log10(power) on [min_scale, max_scale],
% optional MTI (MTI_FILTER), Hamming window across pulses/chirps (FMCW range
% window still follows FMCW_RANGE_WINDOW); FMCW also drops its first chirp
% (it is distorted).
%
% FMCW range window (FMCW_RANGE_WINDOW): the radar uses 'hann', which keeps
% the leakage's range sidelobes low but makes each target's peak about
% 2 range bins (~11 m) wide. Set 'none' to see FMCW at its full 5.6 m
% resolution. The saved bg_power was made WITH the Hann window, so for any
% other window the FMCW background is rebuilt from the empty-scene capture
% FMCW_BG_FILE, processed with exactly the same settings.
%
% CFAR_ON = true: CA-CFAR, the radars' own ca_cfar_2d(). Cells that are
% not detected are blanked.
%
% PLOT_MODE:
%   'animate' -- one window per file, Play/Pause + frame slider
%   'frames'  -- all 10 frames of a file in one grid
%   'average' -- one map per file from the average power of all frames

clear; clc; close all;
try
    delete(timerfindall);   % clean up playback timers left from a previous run
catch
end

%% --- Files to process (run from the Offline_code folder) ---
PMCW_DIR = fullfile('..', 'data', 'PMCW_data');
FMCW_DIR = fullfile('..', 'data', 'FMCW_data');
files = {
    % PMCW
    fullfile(PMCW_DIR, 'PMCW_empty_scene.mat')
    fullfile(PMCW_DIR, 'PMCW_1_target_45m.mat')
    fullfile(PMCW_DIR, 'PMCW_2_targets_15m.mat')
    fullfile(PMCW_DIR, 'PMCW_2_targets_10m.mat')
    fullfile(PMCW_DIR, 'PMCW_2_targets_9m.mat')
    fullfile(PMCW_DIR, 'PMCW_2_targets_8m.mat')
    fullfile(PMCW_DIR, 'PMCW_2_targets_7m.mat')
    fullfile(PMCW_DIR, 'PMCW_2_targets_6m.mat')
    fullfile(PMCW_DIR, 'PMCW_2_targets_5m.mat')
    % FMCW
    fullfile(FMCW_DIR, 'FMCW_empty_scene.mat')
    fullfile(FMCW_DIR, 'FMCW_1_target_45m.mat')
    fullfile(FMCW_DIR, 'FMCW_2_targets_15m.mat')
    fullfile(FMCW_DIR, 'FMCW_2_targets_10m.mat')
    fullfile(FMCW_DIR, 'FMCW_2_targets_9m.mat')
    fullfile(FMCW_DIR, 'FMCW_2_targets_8m.mat')
    fullfile(FMCW_DIR, 'FMCW_2_targets_7m.mat')
    fullfile(FMCW_DIR, 'FMCW_2_targets_6m.mat')
    fullfile(FMCW_DIR, 'FMCW_2_targets_5m.mat')
};

%% --- Options ---
PLOT_MODE      = 'animate';  % 'animate' | 'frames' | 'average' | 'none'
BG_SOURCE      = 'file';     % 'file' -> compare with the file's own bg_power (radar static detect)
                             % 'none' -> plain range-Doppler map
BG_MODE        = 'ratio_db'; % 'ratio_db' -> 10*log10(power/background), same as the live radar
                             % 'subtract' -> power - background (negatives set to 0)
BG_SCALE       = 1;          % multiply the background by this before comparing
BG_AVG_FRAMES  = 4;          % frames of power averaged per displayed frame (radar: avg_frames = 4)
diff_min_db    = -5;         % 'ratio_db' display floor   (radar: diff_min_db)
diff_max_db    = 30;         % 'ratio_db' display ceiling (radar: diff_max_db)

FMCW_RANGE_WINDOW = 'hann';  % FMCW window along each chirp: 'hann' (radar) | 'hamming' | 'none'
FMCW_BG_FILE   = fullfile(FMCW_DIR, 'FMCW_empty_scene.mat');
                             % empty-scene FMCW capture, used as the background
                             % whenever FMCW_RANGE_WINDOW is not 'hann'

CFAR_ON          = true;     % true -> show only cells that pass the 2-D CA-CFAR
CFAR_PFA         = 1e-4;     % probability of false alarm
CFAR_GUARD_PMCW  = 4;        % guard cells each side (PMCW radar's CFAR)
CFAR_TRAIN_PMCW  = 8;        % training cells each side
CFAR_GUARD_FMCW  = 4;        % guard cells each side (FMCW)
CFAR_TRAIN_FMCW  = 8;        % training cells each side
CFAR_MIN_RANGE   = 10;       % m: ignore detections closer than this (main bang)
CFAR_SIDELOBE_DB = 30;       % drop detections more than this many dB below the strongest
                             % cell at the same range (Doppler sidelobes); Inf = off
CFAR_REGION      = 'live';   % 'live': same region as the live radars (see header)
                             % 'display': only the plotted window (previous version)
ALIGN_TO_BG      = true;     % PMCW: shift each frame so its leakage matches bg_power
PRINT_SUMMARY    = true;     % print zero-velocity detections of every frame

% Only used when BG_SOURCE = 'none':
MTI_FILTER     = false;      % PMCW: pulse-pair canceller; FMCW: phase-aligned canceller
min_scale      = 0;          % log10(power) display window
max_scale      = 18;

USE_FILE_RANGE = false;      % true -> show 0..max_range saved in each file (what the radar showed)
range_max_m    = 400;        % used when USE_FILE_RANGE = false
vel_min_mps    = -100;       % m/s
vel_max_mps    = 100;        % m/s
ANIMATION_DELAY = 0.4;       % 'animate': seconds between frames while playing

c = 3e8;

%% --- FMCW background rebuilt from the empty-scene capture (only if needed) ---
fmcw_bg = [];
if strcmp(BG_SOURCE, 'file') && ~strcmp(FMCW_RANGE_WINDOW, 'hann')
    if ~isfile(FMCW_BG_FILE)
        error('FMCW_BG_FILE not found: %s', FMCW_BG_FILE);
    end
    B = load(FMCW_BG_FILE);
    bg_frames = process_fmcw(B, true, false, FMCW_RANGE_WINDOW);
    fmcw_bg   = mean(cat(3, bg_frames{:}), 3);     % already Doppler x range
    clear B bg_frames
end

for f = 1:numel(files)
    fname = files{f};
    if ~isfile(fname)
        warning('File not found, skipping: %s', fname);
        continue;
    end
    [~, fbase] = fileparts(fname);              % file name without .mat, used as the plot label
    S = load(fname);
    use_bg = strcmp(BG_SOURCE, 'file') && isfield(S, 'bg_power');
    if strcmp(BG_SOURCE, 'file') && ~use_bg
        warning('%s has no bg_power -- showing the plain RD map.', fname);
    end

    %% --- Process (type detected from the file's contents) ---
    if isfield(S, 'tx_code')
        wave = 'PMCW';
        if use_bg && ALIGN_TO_BG
            [S.raw_iq, shifts] = align_to_background(S.raw_iq, S.tx_code, S.bg_power);
            if any(shifts ~= 0)
                fprintf('%s: frames shifted to match the background: %s\n', fbase, mat2str(shifts));
            end
        end
        [power_frames, vel_axis, range_axis] = process_pmcw(S, use_bg, MTI_FILTER);
    elseif isfield(S, 'signal_freq')
        wave = 'FMCW';
        [power_frames, vel_axis, range_axis] = process_fmcw(S, use_bg, MTI_FILTER, FMCW_RANGE_WINDOW);
    else
        warning('%s: neither tx_code (PMCW) nor signal_freq (FMCW) found -- skipping.', fname);
        continue;
    end
    num_frames = numel(power_frames);

    if USE_FILE_RANGE && isfield(S, 'max_range')
        range_max = double(S.max_range);
    else
        range_max = range_max_m;
    end

    %% --- What gets displayed ---
    p_all = mean(cat(3, power_frames{:}), 3);
    disp_frames = cell(1, num_frames);
    lin_frames  = cell(1, num_frames);     % linear version of what is shown, for CFAR
    pow_frames  = power_frames;            % live power behind each frame, for the sidelobe check
    if use_bg
        if strcmp(wave, 'FMCW') && ~isempty(fmcw_bg)
            bg = BG_SCALE * fmcw_bg;                   % rebuilt with the same range window
        else
            bg = BG_SCALE * double(S.bg_power).';      % saved as (range x Doppler) -> (Doppler x range)
        end
        if ~isequal(size(bg), size(p_all))
            error('%s: bg_power is %dx%d but the RD map is %dx%d.', fname, ...
                size(bg, 2), size(bg, 1), size(p_all, 2), size(p_all, 1));
        end
        for k = 1:num_frames
            k0    = max(1, k - BG_AVG_FRAMES + 1);      % rolling average, like the radar
            p_avg = mean(cat(3, power_frames{k0:k}), 3);
            pow_frames{k} = p_avg;
            disp_frames{k} = compare_to_background(p_avg, bg, BG_MODE, diff_min_db, diff_max_db);
            lin_frames{k}  = linear_map(p_avg, bg, BG_MODE, diff_min_db, diff_max_db);
        end
        disp_avg = compare_to_background(p_all, bg, BG_MODE, diff_min_db, diff_max_db);
        lin_avg  = linear_map(p_all, bg, BG_MODE, diff_min_db, diff_max_db);
        if strcmp(BG_MODE, 'ratio_db')
            lo = diff_min_db;  hi = diff_max_db;  cb_label = 'Change vs empty scene [dB]';
            mode_str = sprintf('%s, change vs empty scene', wave);
            if strcmp(wave, 'FMCW') && ~strcmp(FMCW_RANGE_WINDOW, 'hann')
                mode_str = sprintf('%s, range window: %s', mode_str, FMCW_RANGE_WINDOW);
            end
        else
            lo = min_scale;    hi = max_scale;    cb_label = 'log10(power - background)';
            mode_str = sprintf('%s, background subtracted', wave);
        end
    else
        for k = 1:num_frames
            disp_frames{k} = log10(power_frames{k} + 1e-10);
            lin_frames{k}  = power_frames{k};
        end
        disp_avg = log10(p_all + 1e-10);
        lin_avg  = p_all;
        lo = min_scale;  hi = max_scale;  cb_label = 'log10(power)';
        if MTI_FILTER
            mode_str = sprintf('%s, MTI on', wave);
        else
            mode_str = sprintf('%s, MTI off', wave);
        end
    end

    %% --- CFAR ---
    if CFAR_ON
        if strcmp(wave, 'PMCW')
            g = CFAR_GUARD_PMCW;  t = CFAR_TRAIN_PMCW;
        else
            g = CFAR_GUARD_FMCW;  t = CFAR_TRAIN_FMCW;
        end
        if strcmp(CFAR_REGION, 'live')
            % same region as the live radars: 256 central velocity bins;
            % PMCW: range bins 1..120 with the last 12 bins placed in front
            Mv = numel(vel_axis);  c0 = floor(Mv/2) + 1;  nv = min(256, 2*floor(Mv/2));
            rows = (c0 - nv/2) : (c0 + nv/2 - 1);
            if strcmp(wave, 'PMCW')
                Nr = numel(range_axis);
                cols = [Nr-11:Nr, 1:120];  npre = 12;
            else
                cols = 1:numel(range_axis);  npre = 0;
            end
        else
            % CFAR only on the displayed window (0..range_max, vel_min..vel_max)
            rows = find(vel_axis >= vel_min_mps & vel_axis <= vel_max_mps);
            cols = find(range_axis >= 0 & range_axis <= range_max);  npre = 0;
        end
        det_frames = cell(1, num_frames);
        for k = 1:num_frames
            det = cfar_detect(lin_frames{k}, pow_frames{k}, rows, cols, npre, range_axis, ...
                              g, t, CFAR_PFA, CFAR_MIN_RANGE, CFAR_SIDELOBE_DB);
            disp_frames{k}(~det) = lo;
            det_frames{k} = det;
        end
        if PRINT_SUMMARY
            [~, v0] = min(abs(vel_axis));
            fprintf('%s (%s) -- zero-velocity detections, range [m]:\n', fbase, wave);
            for k = 1:num_frames
                r = range_axis(det_frames{k}(v0, :) & range_axis >= 0 & range_axis <= 80);
                fprintf('   frame %2d: %s\n', k, mat2str(round(r*10)/10));
            end
        end
        det = cfar_detect(lin_avg, p_all, rows, cols, npre, range_axis, ...
                          g, t, CFAR_PFA, CFAR_MIN_RANGE, CFAR_SIDELOBE_DB);
        disp_avg(~det) = lo;
        mode_str = sprintf('%s, CA-CFAR (Pfa %.0e)', mode_str, CFAR_PFA);
    end

    %% --- Plot ---
    switch PLOT_MODE
        case 'animate'
            play_animated_rd(fbase, disp_frames, vel_axis, range_axis, ...
                vel_min_mps, vel_max_mps, range_max, lo, hi, cb_label, mode_str, ANIMATION_DELAY);

        case 'frames'
            n_cols = ceil(num_frames / 2);
            figure('Name', fbase, 'Color', 'w', 'Position', [50 50 1700 650]);
            tl = tiledlayout(2, n_cols, 'TileSpacing', 'compact', 'Padding', 'compact');
            title(tl, {fbase, mode_str}, 'Interpreter', 'none', 'FontSize', 14);
            for k = 1:num_frames
                nexttile;
                imagesc(vel_axis, range_axis, disp_frames{k}.');
                axis xy;
                xlim([vel_min_mps, vel_max_mps]);
                ylim([0, range_max]);
                caxis([lo, hi]);
                colormap(inferno_colormap());
                title(sprintf('Frame %d', k));
                if k > n_cols, xlabel('Velocity [m/s]'); end
                if mod(k-1, n_cols) == 0, ylabel('Range [m]'); end
            end
            cb = colorbar;
            cb.Layout.Tile = 'east';
            ylabel(cb, cb_label);

        case 'average'
            figure('Name', fbase, 'Color', 'w');
            imagesc(vel_axis, range_axis, disp_avg.');
            axis xy;
            xlim([vel_min_mps, vel_max_mps]);
            ylim([0, range_max]);
            caxis([lo, hi]);
            colormap(inferno_colormap());
            xlabel('Velocity [m/s]', 'FontSize', 14);
            ylabel('Range [m]', 'FontSize', 14);
            title({fbase, sprintf('%s, average of %d frames', mode_str, num_frames)}, ...
                  'Interpreter', 'none', 'FontSize', 13);
            cb = colorbar;
            ylabel(cb, cb_label);
            set(gca, 'FontSize', 12);

        case 'none'
            % no plot (use with PRINT_SUMMARY)

        otherwise
            error('Unknown PLOT_MODE: %s', PLOT_MODE);
    end
end

%% ======================= local functions =======================

function [raw_iq, shifts] = align_to_background(raw_iq, tx_code, bg_power)
%ALIGN_TO_BACKGROUND Shift every PMCW frame so that its transmitter leakage
%   sits in the same range bins as in the empty-scene background.
%   The live sync places the strongest leakage sample in bin 1, but the
%   leakage straddles two samples of almost equal power, so some frames end
%   up one bin early. The zero-velocity range profile of each frame near
%   0 m is compared with that of bg_power for circular shifts of -2..+2
%   samples; the best-matching shift is applied to the raw samples (a
%   circular shift of the input shifts the matched-filter output equally).
    [num_frames, M, N] = size(raw_iq);
    tf  = conj(fft(double(tx_code(:).'), N));
    pb  = double(bg_power(:, floor(M/2) + 1)).';         % background, zero velocity
    idx = mod(-3:3, N) + 1;                              % bins around 0 m
    b   = sqrt(pb(idx));  b = b / norm(b);
    shifts = zeros(1, num_frames);
    for k = 1:num_frames
        data = double(squeeze(raw_iq(k, :, :)));          % M x N
        pf   = abs(mean(ifft(fft(data, N, 2) .* tf, [], 2), 1)).^2;
        best = -Inf;
        for s = -2:2
            q = sqrt(circshift(pf, s));  q = q(idx);  q = q / norm(q);
            score = sum(q .* b);
            if score > best + 1e-9, best = score; shifts(k) = s; end
        end
        if shifts(k) ~= 0
            raw_iq(k, :, :) = reshape(circshift(data, shifts(k), 2), [1 M N]);
        end
    end
end

function [power_frames, vel_axis, range_axis] = process_pmcw(S, use_bg, mti_on)
%PROCESS_PMCW PMCW range-Doppler power per frame.
%   use_bg = true -> the radar's static-detect chain: MTI off, Hann window
%   across pulses (np.hanning), no other changes, so the result lines up
%   with bg_power. Otherwise: optional pulse-pair MTI, Hamming window.
    c = 3e8;
    raw_iq      = S.raw_iq;                              % frames x pulses x samples
    tx_code     = double(S.tx_code(:).');
    sample_rate = double(S.sample_rate);
    output_freq = double(S.output_freq);
    [num_frames, M, N] = size(raw_iq);

    range_axis = (0:N-1) / sample_rate * c / 2;          % m
    PRF        = sample_rate / N;
    vel_axis   = ((0:M-1) - floor(M/2)) * PRF / M * (c / output_freq) / 2;   % m/s, exact fftshift bins

    if use_bg
        win = hann(M);           % = numpy np.hanning(M)
        mti_on = false;
    else
        win = hamming(M);
    end
    tx_fft = fft(tx_code, N);

    power_frames = cell(1, num_frames);
    for k = 1:num_frames
        data = double(squeeze(raw_iq(k, :, :)));          % M x N
        if mti_on
            mti_data = zeros(size(data));
            mti_data(1:end-1, :) = data(2:end, :) - data(1:end-1, :);
            mti_data(end, :) = mti_data(end-1, :);
            data = mti_data;
        end
        matched = ifft(fft(data, N, 2) .* conj(tx_fft), [], 2);   % matched filter per pulse
        matched = matched .* win;                                 % taper across pulses
        rd = fftshift(fft(matched, [], 1), 1);                    % Doppler FFT
        power_frames{k} = abs(rd).^2;                             % M x N
    end
end

function [power_frames, vel_axis, range_axis] = process_fmcw(S, use_bg, mti_on, rwin_type)
%PROCESS_FMCW FMCW range-Doppler power per frame.
%   use_bg = true -> the radar's static-detect chain: all 256 chirps, MTI
%   off, Hann window along each chirp and across chirps, then the 2-D FFT
%   with both axes shifted (= numpy fftshift(fft2(...))). The Hann window
%   gives the distorted first chirp zero weight, so it does no harm here.
%   Otherwise: first chirp dropped, optional phase-aligned MTI (as in the
%   live FMCW radar), Hamming window across chirps.
%   rwin_type sets the window along each chirp: 'hann' | 'hamming' | 'none'.
    c = 3e8;
    raw_iq      = S.raw_iq;                              % frames x chirps x samples
    sample_rate = double(S.sample_rate);
    signal_freq = double(S.signal_freq);
    chirp_BW    = double(S.chirp_BW);
    ramp_s      = double(S.ramp_time_us) * 1e-6;
    PRI_s       = double(S.PRI_ms) * 1e-3;
    output_freq = double(S.output_freq);

    if use_bg
        first = 1;  mti_on = false;
    else
        first = 2;               % drop the distorted first chirp
    end
    raw_iq = raw_iq(:, first:end, :);
    [num_frames, M, N] = size(raw_iq);

    slope      = chirp_BW / ramp_s;
    beat       = ((0:N-1) - floor(N/2)) * sample_rate / N;
    range_axis = (beat - signal_freq) * c / (2 * slope);           % m
    vel_axis   = ((0:M-1) - floor(M/2)) / (PRI_s * M) * (c / output_freq) / 2;   % m/s

    if nargin < 4, rwin_type = 'hann'; end
    switch rwin_type                          % window along each chirp (range)
        case 'hann',    rwin = hann(N).';
        case 'hamming', rwin = hamming(N).';
        case 'none',    rwin = ones(1, N);
        otherwise, error('Unknown FMCW_RANGE_WINDOW: %s', rwin_type);
    end
    if use_bg
        dwin = hann(M);                       % across chirps: Hann, like the radar
    else
        dwin = hamming(M);
    end

    power_frames = cell(1, num_frames);
    for k = 1:num_frames
        data = double(squeeze(raw_iq(k, :, :)));          % M x N
        if mti_on
            ph = angle(sum(data(1:end-1, :) .* conj(data(2:end, :)), 2));
            mti_data = zeros(size(data));
            mti_data(1:end-1, :) = data(2:end, :) - data(1:end-1, :) .* exp(-1j * ph);
            mti_data(end, :) = mti_data(end-1, :);
            data = mti_data;
        end
        data = data .* rwin .* dwin;
        rd = fftshift(fftshift(fft(fft(data, [], 2), [], 1), 2), 1);   % range FFT, Doppler FFT
        power_frames{k} = abs(rd).^2;                                 % M x N
    end
end

function out = compare_to_background(p, bg, mode, lo_db, hi_db)
%COMPARE_TO_BACKGROUND Live power map vs the empty-scene power map.
%   'ratio_db' : the live radar's change_map_db():
%                clip(10*log10((p + 1e-12) / (bg + 1e-12)), lo_db, hi_db)
%   'subtract' : log10(max(p - bg, 0) + 1e-10)
    switch mode
        case 'ratio_db'
            out = min(max(10*log10((p + 1e-12) ./ (bg + 1e-12)), lo_db), hi_db);
        case 'subtract'
            out = log10(max(p - bg, 0) + 1e-10);
        otherwise
            error('Unknown BG_MODE: %s', mode);
    end
end

function out = linear_map(p, bg, mode, lo_db, hi_db)
%LINEAR_MAP Linear (not dB) version of the displayed quantity, for CFAR.
%   For 'ratio_db' the change is limited to the displayed [lo_db, hi_db]
%   range first, so a few extreme cells can't inflate CFAR's noise estimate.
    switch mode
        case 'ratio_db'
            out = 10 .^ (min(max(10*log10((p + 1e-12) ./ (bg + 1e-12)), lo_db), hi_db) / 10);
        case 'subtract', out = max(p - bg, 0);
        otherwise, error('Unknown BG_MODE: %s', mode);
    end
end

function det = cfar_detect(lin_map, pow_map, rows, cols, npre, range_axis, g, t, pfa, min_range, sidelobe_db)
%CFAR_DETECT CA-CFAR on the region (rows, cols), then two clean-up steps.
%   The first npre columns of cols only provide training cells (the far
%   range bins placed in front of bin 1); no detections are kept there.
    det = false(size(lin_map));
    [~, d] = ca_cfar_2d(lin_map(rows, cols), g, g, t, t, pfa);
    det(rows, cols(npre+1:end)) = d(:, npre+1:end);

    % 1. no detections closer than min_range (main bang)
    det(:, range_axis < min_range) = false;

    % 2. drop Doppler sidelobes: cells far below the strongest cell at the same range
    p_db = 10*log10(pow_map(rows, :) + 1e-12);
    peak = max(p_db, [], 1);
    det(rows, :) = det(rows, :) & (p_db >= peak - sidelobe_db);
end

function [threshold, detections] = ca_cfar_2d(power_map, guard_r, guard_d, train_r, train_d, pfa)
%CA_CFAR_2D 2D cell-averaging CFAR -- same algorithm as the live radars'
%   ca_cfar_2d(): a square training window around each cell with a square
%   guard + cell-under-test hole in the middle, wrap-around edges.
%   Dimension 1 = Doppler, dimension 2 = range.
    win_r = 2 * (train_r + guard_r) + 1;
    win_d = 2 * (train_d + guard_d) + 1;
    grd_r = 2 * guard_r + 1;
    grd_d = 2 * guard_d + 1;
    N_train = win_r * win_d - grd_r * grd_d;          % number of training cells

    kernel = ones(win_r, win_d);
    kernel(train_r + (1:grd_r), train_d + (1:grd_d)) = 0;   % punch out guard + CUT
    kernel = kernel / N_train;                         % mean of the training cells

    pr = (win_r - 1) / 2;  pd = (win_d - 1) / 2;       % wrap-around padding (conv2 has no 'wrap')
    [nr, nd] = size(power_map);
    padded = power_map(mod((1:nr + 2*pr) - pr - 1, nr) + 1, mod((1:nd + 2*pd) - pd - 1, nd) + 1);
    noise_est = conv2(padded, kernel, 'valid');

    alpha      = N_train * (pfa ^ (-1 / N_train) - 1); % CA-CFAR threshold factor
    threshold  = alpha * noise_est;
    detections = power_map > threshold;
end

function play_animated_rd(fbase, disp_frames, vel_axis, range_axis, ...
                          vel_min, vel_max, range_max, lo, hi, cb_label, mode_str, frame_delay)
%PLAY_ANIMATED_RD One window per file with Play/Pause and a frame slider.
%   The title's first line is the file name. Callbacks are nested
%   functions sharing this function's workspace.
    num_frames = numel(disp_frames);

    fig = figure('Name', fbase, 'Color', 'w', 'Position', [100 100 860 700]);
    ax  = axes('Parent', fig, 'Position', [0.12 0.24 0.72 0.64]);
    im  = imagesc(ax, vel_axis, range_axis, disp_frames{1}.');
    axis(ax, 'xy');
    xlim(ax, [vel_min, vel_max]);
    ylim(ax, [0, range_max]);
    caxis(ax, [lo, hi]);
    colormap(ax, inferno_colormap());
    xlabel(ax, 'Velocity [m/s]', 'FontSize', 13);
    ylabel(ax, 'Range [m]', 'FontSize', 13);
    cb = colorbar(ax);
    ylabel(cb, cb_label);
    ttl = title(ax, '', 'Interpreter', 'none', 'FontSize', 12);
    set(ax, 'FontSize', 11);

    play_btn = uicontrol('Parent', fig, 'Style', 'togglebutton', 'String', 'Play', ...
        'Units', 'normalized', 'Position', [0.12 0.06 0.15 0.08], 'FontSize', 11, ...
        'Callback', @toggle_play);
    step = 1 / max(num_frames - 1, 1);
    slider = uicontrol('Parent', fig, 'Style', 'slider', 'Min', 1, 'Max', max(num_frames, 2), ...
        'Value', 1, 'SliderStep', [step, step], ...
        'Units', 'normalized', 'Position', [0.32 0.08 0.52 0.05], 'Callback', @manual_seek);
    tmr = timer('ExecutionMode', 'fixedSpacing', 'Period', frame_delay, ...
                'TimerFcn', @(~, ~) advance_frame());
    fig.CloseRequestFcn = @(~, ~) cleanup_and_close();

    update_display(1);

    function update_display(k)
        set(im, 'CData', disp_frames{k}.');
        set(ttl, 'String', {fbase, sprintf('%s -- Frame %d/%d', mode_str, k, num_frames)});
        set(slider, 'Value', k);
    end

    function advance_frame()
        if ~isgraphics(fig)
            if isvalid(tmr), stop(tmr); delete(tmr); end
            return;
        end
        k = mod(round(slider.Value), num_frames) + 1;
        update_display(k);
    end

    function toggle_play(src, ~)
        if src.Value
            src.String = 'Pause';
            start(tmr);
        else
            src.String = 'Play';
            if strcmp(tmr.Running, 'on'), stop(tmr); end
        end
    end

    function manual_seek(src, ~)
        play_btn.Value = 0;
        play_btn.String = 'Play';
        if strcmp(tmr.Running, 'on'), stop(tmr); end
        update_display(min(max(round(src.Value), 1), num_frames));
    end

    function cleanup_and_close()
        if isvalid(tmr)
            if strcmp(tmr.Running, 'on'), stop(tmr); end
            delete(tmr);
        end
        delete(fig);
    end
end

function cmap = inferno_colormap()
%INFERNO_COLORMAP Matplotlib's 'inferno' colormap, 256 entries, for
%   visual parity with the Python radar script's RD map plots.
cmap = [
    0.001462 0.000466 0.013866
    0.002267 0.001270 0.018570
    0.003299 0.002249 0.024239
    0.004547 0.003392 0.030909
    0.006006 0.004692 0.038558
    0.007676 0.006136 0.046836
    0.009561 0.007713 0.055143
    0.011663 0.009417 0.063460
    0.013995 0.011225 0.071862
    0.016561 0.013136 0.080282
    0.019373 0.015133 0.088767
    0.022447 0.017199 0.097327
    0.025793 0.019331 0.105930
    0.029432 0.021503 0.114621
    0.033385 0.023702 0.123397
    0.037668 0.025921 0.132232
    0.042253 0.028139 0.141141
    0.046915 0.030324 0.150164
    0.051644 0.032474 0.159254
    0.056449 0.034569 0.168414
    0.061340 0.036590 0.177642
    0.066331 0.038504 0.186962
    0.071429 0.040294 0.196354
    0.076637 0.041905 0.205799
    0.081962 0.043328 0.215289
    0.087411 0.044556 0.224813
    0.092990 0.045583 0.234358
    0.098702 0.046402 0.243904
    0.104551 0.047008 0.253430
    0.110536 0.047399 0.262912
    0.116656 0.047574 0.272321
    0.122908 0.047536 0.281624
    0.129285 0.047293 0.290788
    0.135778 0.046856 0.299776
    0.142378 0.046242 0.308553
    0.149073 0.045468 0.317085
    0.155850 0.044559 0.325338
    0.162689 0.043554 0.333277
    0.169575 0.042489 0.340874
    0.176493 0.041402 0.348111
    0.183429 0.040329 0.354971
    0.190367 0.039309 0.361447
    0.197297 0.038400 0.367535
    0.204209 0.037632 0.373238
    0.211095 0.037030 0.378563
    0.217949 0.036615 0.383522
    0.224763 0.036405 0.388129
    0.231538 0.036405 0.392400
    0.238273 0.036621 0.396353
    0.244967 0.037055 0.400007
    0.251620 0.037705 0.403378
    0.258234 0.038571 0.406485
    0.264810 0.039647 0.409345
    0.271347 0.040922 0.411976
    0.277850 0.042353 0.414392
    0.284321 0.043933 0.416608
    0.290763 0.045644 0.418637
    0.297178 0.047470 0.420491
    0.303568 0.049396 0.422182
    0.309935 0.051407 0.423721
    0.316282 0.053490 0.425116
    0.322610 0.055634 0.426377
    0.328921 0.057827 0.427511
    0.335217 0.060060 0.428524
    0.341500 0.062325 0.429425
    0.347771 0.064616 0.430217
    0.354032 0.066925 0.430906
    0.360284 0.069247 0.431497
    0.366529 0.071579 0.431994
    0.372768 0.073915 0.432400
    0.379001 0.076253 0.432719
    0.385228 0.078591 0.432955
    0.391453 0.080927 0.433109
    0.397674 0.083257 0.433183
    0.403894 0.085580 0.433179
    0.410113 0.087896 0.433098
    0.416331 0.090203 0.432943
    0.422549 0.092501 0.432714
    0.428768 0.094790 0.432412
    0.434987 0.097069 0.432039
    0.441207 0.099338 0.431594
    0.447428 0.101597 0.431080
    0.453651 0.103848 0.430498
    0.459875 0.106089 0.429846
    0.466100 0.108322 0.429125
    0.472328 0.110547 0.428334
    0.478558 0.112764 0.427475
    0.484789 0.114974 0.426548
    0.491022 0.117179 0.425552
    0.497257 0.119379 0.424488
    0.503493 0.121575 0.423356
    0.509730 0.123769 0.422156
    0.515967 0.125960 0.420887
    0.522206 0.128150 0.419549
    0.528444 0.130341 0.418142
    0.534683 0.132534 0.416667
    0.540920 0.134729 0.415123
    0.547157 0.136929 0.413511
    0.553392 0.139134 0.411829
    0.559624 0.141346 0.410078
    0.565854 0.143567 0.408258
    0.572081 0.145797 0.406369
    0.578304 0.148039 0.404411
    0.584521 0.150294 0.402385
    0.590734 0.152563 0.400290
    0.596940 0.154848 0.398125
    0.603139 0.157151 0.395891
    0.609330 0.159474 0.393589
    0.615513 0.161817 0.391219
    0.621685 0.164184 0.388781
    0.627847 0.166575 0.386276
    0.633998 0.168992 0.383704
    0.640135 0.171438 0.381065
    0.646260 0.173914 0.378359
    0.652369 0.176421 0.375586
    0.658463 0.178962 0.372748
    0.664540 0.181539 0.369846
    0.670599 0.184153 0.366879
    0.676638 0.186807 0.363849
    0.682656 0.189501 0.360757
    0.688653 0.192239 0.357603
    0.694627 0.195021 0.354388
    0.700576 0.197851 0.351113
    0.706500 0.200728 0.347777
    0.712396 0.203656 0.344383
    0.718264 0.206636 0.340931
    0.724103 0.209670 0.337424
    0.729909 0.212759 0.333861
    0.735683 0.215906 0.330245
    0.741423 0.219112 0.326576
    0.747127 0.222378 0.322856
    0.752794 0.225706 0.319085
    0.758422 0.229097 0.315266
    0.764010 0.232554 0.311399
    0.769556 0.236077 0.307485
    0.775059 0.239667 0.303526
    0.780517 0.243327 0.299523
    0.785929 0.247056 0.295477
    0.791293 0.250856 0.291390
    0.796607 0.254728 0.287264
    0.801871 0.258674 0.283099
    0.807082 0.262692 0.278898
    0.812239 0.266786 0.274661
    0.817341 0.270954 0.270390
    0.822386 0.275197 0.266085
    0.827372 0.279517 0.261750
    0.832299 0.283913 0.257383
    0.837165 0.288385 0.252988
    0.841969 0.292933 0.248564
    0.846709 0.297559 0.244113
    0.851384 0.302260 0.239636
    0.855992 0.307038 0.235133
    0.860533 0.311892 0.230606
    0.865006 0.316822 0.226055
    0.869409 0.321827 0.221482
    0.873741 0.326906 0.216886
    0.878001 0.332060 0.212268
    0.882188 0.337287 0.207628
    0.886302 0.342586 0.202968
    0.890341 0.347957 0.198286
    0.894305 0.353399 0.193584
    0.898192 0.358911 0.188860
    0.902003 0.364492 0.184116
    0.905735 0.370140 0.179350
    0.909390 0.375856 0.174563
    0.912966 0.381636 0.169755
    0.916462 0.387481 0.164924
    0.919879 0.393389 0.160070
    0.923215 0.399359 0.155193
    0.926470 0.405389 0.150292
    0.929644 0.411479 0.145367
    0.932737 0.417627 0.140417
    0.935747 0.423831 0.135440
    0.938675 0.430091 0.130438
    0.941521 0.436405 0.125409
    0.944285 0.442772 0.120354
    0.946965 0.449191 0.115272
    0.949562 0.455660 0.110164
    0.952075 0.462178 0.105031
    0.954506 0.468744 0.099874
    0.956852 0.475356 0.094695
    0.959114 0.482014 0.089499
    0.961293 0.488716 0.084289
    0.963387 0.495462 0.079073
    0.965397 0.502249 0.073859
    0.967322 0.509078 0.068659
    0.969163 0.515946 0.063488
    0.970919 0.522853 0.058367
    0.972590 0.529798 0.053324
    0.974176 0.536780 0.048392
    0.975677 0.543798 0.043618
    0.977092 0.550850 0.039050
    0.978422 0.557937 0.034931
    0.979666 0.565057 0.031409
    0.980824 0.572209 0.028508
    0.981895 0.579392 0.026250
    0.982881 0.586606 0.024661
    0.983779 0.593849 0.023770
    0.984591 0.601122 0.023606
    0.985315 0.608422 0.024202
    0.985952 0.615750 0.025592
    0.986502 0.623105 0.027814
    0.986964 0.630485 0.030908
    0.987337 0.637890 0.034916
    0.987622 0.645320 0.039886
    0.987819 0.652773 0.045581
    0.987926 0.660250 0.051750
    0.987945 0.667748 0.058329
    0.987874 0.675267 0.065257
    0.987714 0.682807 0.072489
    0.987464 0.690366 0.079990
    0.987124 0.697944 0.087731
    0.986694 0.705540 0.095694
    0.986175 0.713153 0.103863
    0.985566 0.720782 0.112229
    0.984865 0.728427 0.120785
    0.984075 0.736087 0.129527
    0.983196 0.743758 0.138453
    0.982228 0.751442 0.147565
    0.981173 0.759135 0.156863
    0.980032 0.766837 0.166353
    0.978806 0.774545 0.176037
    0.977497 0.782258 0.185923
    0.976108 0.789974 0.196018
    0.974638 0.797692 0.206332
    0.973088 0.805409 0.216877
    0.971468 0.813122 0.227658
    0.969783 0.820825 0.238686
    0.968041 0.828515 0.249972
    0.966243 0.836191 0.261534
    0.964394 0.843848 0.273391
    0.962517 0.851476 0.285546
    0.960626 0.859069 0.298010
    0.958720 0.866624 0.310820
    0.956834 0.874129 0.323974
    0.954997 0.881569 0.337475
    0.953215 0.888942 0.351369
    0.951546 0.896226 0.365627
    0.950018 0.903409 0.380271
    0.948683 0.910473 0.395289
    0.947594 0.917399 0.410665
    0.946809 0.924168 0.426373
    0.946392 0.930761 0.442367
    0.946403 0.937159 0.458592
    0.946903 0.943348 0.474970
    0.947937 0.949318 0.491426
    0.949545 0.955063 0.507860
    0.951740 0.960587 0.524203
    0.954529 0.965896 0.540361
    0.957896 0.971003 0.556275
    0.961812 0.975924 0.571925
    0.966249 0.980678 0.587206
    0.971162 0.985282 0.602154
    0.976511 0.989753 0.616760
    0.982257 0.994109 0.631017
    0.988362 0.998364 0.644924
];
end
