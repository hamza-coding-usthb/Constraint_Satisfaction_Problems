% --- Include all code from generate2.pl ---
:- include('generator.pl').

% --- Include all code from fc.pl ---
:- include('fc.pl').


% --- Include all code from fc.pl ---
:- include('sra.pl').

% Simple entry point to run FC on a single generated CSP using the new code structure
run_fc(Size, Density) :-
    generer_csp(Size, Density, Matrix),
    format('Generated CSP Matrix for Size ~d and Density ~f\n', [Size, Density]),

    % Make sure the value_map is set up before forward checking
   
    setup_value_map,

    statistics(runtime, [Start|_]),
    ( forward_checking(Matrix, Solution) ->
        statistics(runtime, [End|_]),
        Time is End - Start,
        format('Solution found in ~d ms: ~w\n', [Time, Solution])
    ; % If no solution is found
        statistics(runtime, [End|_]),
        Time is End - Start,
        format('No solution found. Time taken: ~d ms\n', [Time])
    ).

% Simple entry point to run SRA on a single generated CSP
run_sra(Size, Density) :-
    generer_csp(Size, Density, Matrix),
    format('Generated CSP Matrix for Size ~d and Density ~f\n', [Size, Density]),

    statistics(runtime, [Start|_]),
    ( simple_backtracking(Matrix, Solution) ->
        statistics(runtime, [End|_]),
        Time is End - Start,
        format('Solution found in ~d ms: ~w\n', [Time, Solution])
    ; % If no solution is found
        statistics(runtime, [End|_]),
        Time is End - Start,
        format('No solution found. Time taken: ~d ms\n', [Time])
    ).

% Example query:
% ?- run_fc(5, 0.3).
%
% This will generate a CSP with size 5 and density 0.3, solve it using the new forward checking
% approach (with domain compounds, AC-3, etc.), and print the solution and the time it took.
