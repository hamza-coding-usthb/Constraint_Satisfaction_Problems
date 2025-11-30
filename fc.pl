% ---------------------------
% Domain and Value Index Setup
% ---------------------------
:- dynamic value_map/2.

domaine([1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20]).

setup_value_map :-
    domaine(Domain),
    retractall(value_map(_,_)),
    build_value_map(Domain, 1).

build_value_map([], _).
build_value_map([Val|Rest], I) :-
    assertz(value_map(Val, I)),
    I2 is I+1,
    build_value_map(Rest, I2).

value_to_index(Value, Index) :-
    value_map(Value, Index).

% ---------------------------
% Matrix Conversion to Struct
% ---------------------------

% Convert the 3D matrix (N x N of 20x20 blocks) into a structure for O(1) indexing.
list_to_matrix_struct(MatrixList, MatrixStruct) :-
    maplist(list_to_row_struct, MatrixList, RowStructs),
    length(RowStructs, N),
    functor(MatrixStruct, matrix, N),
    fill_compound(MatrixStruct, RowStructs, 1).

list_to_row_struct(RowList, RowStruct) :-
    maplist(list_to_block_struct, RowList, BlockStructs),
    length(BlockStructs, M),
    functor(RowStruct, row, M),
    fill_compound(RowStruct, BlockStructs, 1).

list_to_block_struct(BlockList, BlockStruct) :-
    % BlockList is a 20x20 matrix of integers (0/1)
    length(BlockList, 20),
    functor(BlockStruct, block, 20),
    fill_block(BlockList, BlockStruct, 1).

fill_block([], _, _).
fill_block([Row|Rows], BlockStruct, I) :-
    length(Row, 20),
    functor(RowStruct, row20, 20),
    fill_compound(RowStruct, Row, 1),
    arg(I, BlockStruct, RowStruct),
    I2 is I+1,
    fill_block(Rows, BlockStruct, I2).

fill_compound(_, [], _).
fill_compound(Compound, [H|T], I) :-
    arg(I, Compound, H),
    I2 is I+1,
    fill_compound(Compound, T, I2).

% ---------------------------
% Constraint Matrix Access
% ---------------------------
get_constraint_matrix(MatrixStruct, Var1, Var2, ConstraintBlock) :-
    ( Var1 > Var2 ->
        V1 = Var2, V2 = Var1
    ; V1 = Var1, V2 = Var2
    ),
    arg(V1, MatrixStruct, RowStruct),
    arg(V2, RowStruct, ConstraintBlock).

% Get a single cell from a ConstraintBlock
% ConstraintBlock is block(row20(...), ..., row20(...))
% ValueIndex runs from 1 to 20
get_constraint_value(ConstraintBlock, ValIndex1, ValIndex2, Cell) :-
    arg(ValIndex1, ConstraintBlock, Row20),
    arg(ValIndex2, Row20, Cell).

% ---------------------------
% Unary Constraint Check
% ---------------------------
check_unary_constraints(MatrixStruct, VarIndex, Value) :-
    % For unary constraints: these are on the diagonal of the block at (VarIndex, VarIndex)
    get_constraint_matrix(MatrixStruct, VarIndex, VarIndex, DiagBlock),
    value_to_index(Value, ValIdx),
    get_constraint_value(DiagBlock, ValIdx, ValIdx, 1).

% ---------------------------
% Consistency with Existing Assignments
% ---------------------------
consistent_with_constraints([], _, _, _).
consistent_with_constraints([AssignedVar-AssignedValue | Rest], VarIndex, Value, MatrixStruct) :-
    get_constraint_matrix(MatrixStruct, AssignedVar, VarIndex, Block),
    value_to_index(AssignedValue, AssignedValueIndex),
    value_to_index(Value, ValueIndex),
    get_constraint_value(Block, AssignedValueIndex, ValueIndex, 1),
    consistent_with_constraints(Rest, VarIndex, Value, MatrixStruct).

% ---------------------------
% Domain Initialization and Preprocessing
% ---------------------------
initialize_domains(N, Domain, Domains) :-
    findall(Domain, between(1, N, _), Domains).

% Preprocess domains to remove values that don't satisfy unary constraints
preprocess_domains(MatrixStruct, DomainsIn, DomainsOut) :-
    length(DomainsIn, N),
    preprocess_loop(MatrixStruct, DomainsIn, 1, N, DomainsOut).

preprocess_loop(_, Domains, I, N, Domains) :- I > N, !.
preprocess_loop(MatrixStruct, DomainsIn, I, N, DomainsOut) :-
    nth1(I, DomainsIn, Domain),
    filter_unary(MatrixStruct, I, Domain, Pruned),
    replace_nth(DomainsIn, I, Pruned, NextDomains),
    I2 is I + 1,
    preprocess_loop(MatrixStruct, NextDomains, I2, N, DomainsOut).

filter_unary(MatrixStruct, VarIndex, Domain, PrunedDomain) :-
    include(valid_unary(MatrixStruct, VarIndex), Domain, PrunedDomain).

valid_unary(MatrixStruct, VarIndex, Value) :-
    get_constraint_matrix(MatrixStruct, VarIndex, VarIndex, DiagBlock),
    value_to_index(Value, VI),
    get_constraint_value(DiagBlock, VI, VI, 1).

replace_nth([_|T], 1, X, [X|T]).
replace_nth([H|T], N, X, [H|R]) :-
    N > 1, N2 is N-1,
    replace_nth(T, N2, X, R).

% ---------------------------
% All Assigned Check
% ---------------------------
all_assigned(Assignments, Domains) :-
    length(Assignments, L),
    length(Domains, L).

% ---------------------------
% Variable Selection (MRV)
% ---------------------------
select_unassigned_var_mrv(Domains, VarIndex) :-
    findall((Len,I),
        (nth1(I, Domains, Dom), length(Dom, Len), Len > 1),
        Candidates),
    sort(Candidates, [(MinLen,VarIndex)|_]),
    MinLen > 1.

% ---------------------------
% Forward Checking Domain Update
% ---------------------------
update_domains(Domains, VarIndex, Value, MatrixStruct, NewDomains) :-
    maplist(update_domain(VarIndex, Value, MatrixStruct, Domains), Domains, TempDomains),
    (member([], TempDomains) -> fail ; NewDomains = TempDomains).

update_domain(VarIndex, Value, MatrixStruct, Domains, Domain, NewDomain) :-
    nth1(Index, Domains, Domain),
    ( Index =:= VarIndex ->
        NewDomain = [Value]
    ; Index > VarIndex ->
        get_constraint_matrix(MatrixStruct, VarIndex, Index, Block),
        filter_domain(Domain, Value, Block, NewDomain)
    ; Index < VarIndex ->
        get_constraint_matrix(MatrixStruct, Index, VarIndex, Block),
        filter_domain(Domain, Value, Block, NewDomain)
    ).

filter_domain(Domain, AssignedValue, Block, FilteredDomain) :-
    value_to_index(AssignedValue, AVI),
    % Row corresponding to AVI in Block is checked against each value in Domain
    arg(AVI, Block, Row20), % This gives the row20(...) structure
    include(value_supported(Row20), Domain, FilteredDomain).

value_supported(Row20, Val) :-
    value_to_index(Val, VIndex),
    arg(VIndex, Row20, 1).

% ---------------------------
% Forward Checking Search
% ---------------------------
forward_checking(MatrixList, Solution) :-
    setup_value_map,
    length(MatrixList, N),
    domaine(Domain),
    initialize_domains(N, Domain, Domains0),
    % Convert MatrixList to MatrixStruct
    list_to_matrix_struct(MatrixList, MatrixStruct),
    preprocess_domains(MatrixStruct, Domains0, Domains),
    fc([], Domains, MatrixStruct, Solution).

fc(Assignments, Domains, _, Assignments) :-
    all_assigned(Assignments, Domains), !.
fc(Assignments, Domains, MatrixStruct, Solution) :-
    select_unassigned_var_mrv(Domains, VarIndex),
    nth1(VarIndex, Domains, Domain),
    member(Value, Domain),
    check_unary_constraints(MatrixStruct, VarIndex, Value),
    consistent_with_constraints(Assignments, VarIndex, Value, MatrixStruct),
    update_domains(Domains, VarIndex, Value, MatrixStruct, NewDomains),
    fc([VarIndex-Value|Assignments], NewDomains, MatrixStruct, Solution).

% ---------------------------
% Example Usage
% ---------------------------
% Assume you have generer_csp(N, D, Matrix) defined elsewhere that produces your CSP
% Just call: ?- generer_csp(5, 0.3, M), forward_checking(M, Sol).
% and it will run with the optimizations shown.

% You can further optimize by converting domains into similar compound structures
% and implementing AC-3/MAC if needed.
