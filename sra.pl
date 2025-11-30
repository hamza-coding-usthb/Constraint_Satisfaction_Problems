% Define the domain
domain([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20]).

% Helper predicate to map a domain value to its index
value_to_index(Value, Index) :-
    domain(Domain),
    nth1(Index, Domain, Value).

% Solve the CSP using the Simple Backtracking Algorithm (SRA)
simple_backtracking(Matrix, Solution) :-
    length(Matrix, N), % Number of variables
    writeln('Num variables: '),
    writeln(N),
    domain(Domain),
    initialize_domains_sra(N, Domain, Domains), % Initialize domains for all variables
    sra([], Domains, Matrix, Solution, N). % Pass N to `sra`

% Initialize domains for all variables
initialize_domains_sra(N, Domain, Domains) :-
    findall(Domain, between(1, N, _), Domains).

% Base case: Stop recursion when all variables are assigned
sra(Assignments, _, _, Assignments, N) :-
    all_assigned_sra(Assignments, N),
    !.

% Recursive case: Assign a value to an unassigned variable
sra(Assignments, Domains, Matrix, Solution, N) :-
    select_unassigned_var_sra(Domains, VarIndex),
    nth1(VarIndex, Domains, Domain),
    member(Value, Domain),
    writeln(['Trying variable', VarIndex, 'with value:', Value]),
    consistent_with_constraints_sra(Assignments, VarIndex, Value, Matrix),
    update_domains_sra(Domains, VarIndex, Value, UpdatedDomains),
    sra([VarIndex-Value | Assignments], UpdatedDomains, Matrix, Solution, N).

% Check if all variables are assigned
all_assigned_sra(Assignments, N) :-
    length(Assignments, N).

% Update domains after assigning a value to a variable
update_domains_sra(Domains, VarIndex, Value, UpdatedDomains) :-
    nth1(VarIndex, Domains, _, RestDomains),
    nth1(VarIndex, UpdatedDomains, [Value], RestDomains).

% Select the first truly unassigned variable
select_unassigned_var_sra(Domains, VarIndex) :-
    nth1(VarIndex, Domains, Domain),
    length(Domain, Len),
    Len > 1.  % Must have more than one choice to be unassigned

% Check consistency with existing assignments
consistent_with_constraints_sra([], VarIndex, Value, Matrix) :-
    check_unary_constraints_sra(Matrix, VarIndex, Value).

consistent_with_constraints_sra([AssignedVar-AssignedValue | Rest], VarIndex, Value, Matrix) :-
    check_unary_constraints_sra(Matrix, VarIndex, Value),
    get_constraint_matrix_sra(Matrix, AssignedVar, VarIndex, ConstraintMatrix),
    value_to_index(AssignedValue, AssignedValueIndex),
    value_to_index(Value, ValueIndex),
    nth1(AssignedValueIndex, ConstraintMatrix, Row),
    nth1(ValueIndex, Row, 1),
    consistent_with_constraints_sra(Rest, VarIndex, Value, Matrix).

% Check unary constraints for a variable
check_unary_constraints_sra(Matrix, VarIndex, Value) :-
    writeln(['Checking unary constraints for variable', VarIndex, 'with value', Value]),
    nth1(VarIndex, Matrix, Row),
    nth1(VarIndex, Row, IdentityMatrix),
    value_to_index(Value, ValueIndex),
    nth1(ValueIndex, IdentityMatrix, UnaryConstraintsRow),
    nth1(ValueIndex, UnaryConstraintsRow, 1),
    writeln(['Unary constraint satisfied for', VarIndex, 'with value', Value]).

% Get the constraint matrix for two variables from the upper triangle
get_constraint_matrix_sra(Matrix, Var1, Var2, ConstraintMatrix) :-
    ( Var1 > Var2 ->
        V1 = Var2,
        V2 = Var1
    ; V1 = Var1,
      V2 = Var2
    ),
    nth1(V1, Matrix, Row),
    nth1(V2, Row, ConstraintMatrix).

% Solve the CSP
solve_matrix_sra(Matrix) :-
    (   simple_backtracking(Matrix, Solution) ->
        writeln('Solution:'),
        writeln(Solution)
    ;   writeln('No solution found. All options exhausted.')
    ).
