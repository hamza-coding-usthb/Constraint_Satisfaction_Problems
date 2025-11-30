# Prolog CSP Solver

This project provides a framework for generating and solving Constraint Satisfaction Problems (CSPs) in Prolog. It includes a CSP generator and two different solving algorithms: a Simple Backtracking Algorithm (SRA) and a more advanced Forward Checking (FC) algorithm with the Minimum Remaining Values (MRV) heuristic.

## Table of Contents

- [Project Structure](#project-structure)
- [Core Concepts](#core-concepts)
  - [CSP Representation](#csp-representation)
  - [Domain](#domain)
- [Scripts Overview](#scripts-overview)
  - [`generator.pl`](#generatorpl)
  - `sra.pl`
  - `fc.pl`
  - `launch.pl`
- Algorithms
  - Simple Backtracking Algorithm (SRA)
  - Forward Checking (FC) with MRV
- How to Run
  - Prerequisites
  - Running a Solver
- Future Improvements

## Project Structure

The project is organized into four main Prolog files:

├── launch.pl # Main entry point to run the solvers ├── generator.pl # Generates random CSPs ├── sra.pl # Implements the Simple Backtracking Algorithm └── fc.pl # Implements the Forward Checking algorithm


## Core Concepts

### CSP Representation

A CSP is defined by a set of variables, their domains, and a set of constraints. In this project, a CSP is represented by a complex matrix structure:

-   It's an `N x N` matrix, where `N` is the number of variables.
-   Each element `(I, J)` of this matrix is another `20 x 20` matrix (a "block") that represents the constraints.
-   **Unary Constraints**: The diagonal block `(I, I)` defines the unary constraints for variable `I`. A value `V` is allowed for variable `I` if the element `(v, v)` in this block is `1`, where `v` is the index corresponding to `V`.
-   **Binary Constraints**: The off-diagonal block `(I, J)` defines the binary constraints between variables `I` and `J`. A pair of values `(V1, V2)` is allowed for the pair of variables `(I, J)` if the element `(v1, v2)` in the block is `1`, where `v1` and `v2` are the indices for `V1` and `V2`.

### Domain

All variables share the same discrete domain of integers from 1 to 20, as defined in `sra.pl` and `fc.pl`.

## Scripts Overview

### `generator.pl`

This script is responsible for creating random CSPs based on two parameters: size and density.

-   **`generer_csp(Size, Density, Matrix)`**: The main predicate that generates a CSP.
    -   `Size` (N): The number of variables.
    -   `Density` (D): A value between 0.0 and 1.0 that controls the "tightness" of the problem by determining the number of constraints to add.
-   It starts by creating a minimally constrained problem (all values and pairs are allowed) and then randomly adds unary and binary constraints until the desired density is reached.

### `sra.pl`

This file contains the implementation of a **Simple Backtracking Algorithm (SRA)**.

-   **`simple_backtracking(Matrix, Solution)`**: The entry point for the solver.
-   **Variable Selection**: It uses a static, sequential ordering, selecting variables from 1 to N.
-   **Value Selection**: It tries values from the domain in their natural ascending order (1, 2, 3, ...).
-   **Constraint Checking**: When a value is assigned to a variable, it checks for consistency against all previously assigned variables. It does not prune the domains of future variables.

### `fc.pl`

This file implements a more efficient **Forward Checking (FC)** algorithm.

-   **`forward_checking(Matrix, Solution)`**: The entry point for this solver.
-   **Data Structure**: It converts the input list-based matrix into a structure of nested compound terms. This provides more efficient O(1) access to constraint blocks, which is crucial for performance.
-   **Variable Selection**: It uses the **Minimum Remaining Values (MRV)** heuristic to dynamically select the next variable to assign. It chooses the variable with the smallest number of remaining valid values in its domain, which often leads to finding a solution more quickly.
-   **Constraint Propagation**: After assigning a value to a variable, it "looks ahead" and filters the domains of all unassigned ("future") variables, removing values that are inconsistent with the new assignment. If any future variable's domain becomes empty, the algorithm backtracks immediately.

### `launch.pl`

This is the main script used to execute the solvers. It includes the other files and provides a simple interface to run the algorithms.

-   **`run_fc(Size, Density)`**: Generates a CSP of the given size and density and solves it using the Forward Checking algorithm.
-   **`run_sra(Size, Density)`**: (Not present by default, but can be added) Would run the Simple Backtracking algorithm.

The script measures and prints the execution time and the solution if one is found.

## Algorithms

### Simple Backtracking Algorithm (SRA)

SRA is a basic, uninformed search algorithm. It explores the search space by incrementally building a solution.

1.  Select the next unassigned variable.
2.  Iterate through the values in its domain.
3.  For each value, check if it is consistent with all previous assignments.
4.  If it is consistent, assign the value and recurse.
5.  If not, or if recursion fails, try the next value.
6.  If all values are tried and none lead to a solution, backtrack to the previous variable.

This approach is simple but can be very slow, as it repeatedly discovers the same conflicts.

### Forward Checking (FC) with MRV

Forward Checking is an informed search algorithm that improves upon simple backtracking by reducing the search space more intelligently.

1.  Select the next unassigned variable using the **MRV heuristic**.
2.  Iterate through the values in its domain.
3.  For each value, check its consistency with past assignments.
4.  If consistent, provisionally assign the value and perform **forward checking**: for every *future* (unassigned) variable, remove any values from its domain that conflict with the current assignment.
5.  If no future domain becomes empty, recurse.
6.  If a domain becomes empty, the current path is invalid. Backtrack and restore the domains of the future variables.

This combination of FC and MRV is significantly more efficient than simple backtracking for many CSPs.

## How to Run

### Prerequisites

You need a Prolog interpreter, such as SWI-Prolog.

### Running a Solver

1.  Launch your Prolog interpreter.
2.  Load the main launch file:

    ```prolog
    ?- ['launch.pl'].
    ```

3.  Execute one of the provided run predicates. For example, to generate a CSP with 5 variables and a density of 0.3 and solve it with Forward Checking:

    ```prolog
    ?- run_fc(5, 0.3).
    ```

    The program will then output the generated matrix, the time taken, and the solution found (or a message indicating that no solution exists).

## Future Improvements

-   **Add `run_sra` to `launch.pl`**: Create a `run_sra/2` predicate in `launch.pl` to easily test the simple backtracking algorithm.
-   **Implement AC-3**: The Forward Checking algorithm could be extended to a full **Maintaining Arc Consistency (MAC)** algorithm by using AC-3 to enforce full arc consistency after each variable assignment.
-   **Value Ordering Heuristics**: Implement a value ordering heuristic, such as **Least Constraining Value (LCV)**, which prefers values that rule out the fewest choices for neighboring variables.
-   **Benchmarking**: Create a systematic benchmarking suite to compare the performance of SRA and FC across a wide range of problem sizes and densities.

