#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Operand {
    Reg(usize),
    Val(i64),
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Instruction {
    Inp(usize),
    Add(usize, Operand),
    Mul(usize, Operand),
    Div(usize, Operand),
    Mod(usize, Operand),
    Eql(usize, Operand),
}

fn parse_reg(s: &str) -> usize {
    match s {
        "w" => 0,
        "x" => 1,
        "y" => 2,
        "z" => 3,
        _ => panic!("Invalid register: {}", s),
    }
}

fn parse_operand(s: &str) -> Operand {
    match s {
        "w" => Operand::Reg(0),
        "x" => Operand::Reg(1),
        "y" => Operand::Reg(2),
        "z" => Operand::Reg(3),
        _ => Operand::Val(s.parse::<i64>().expect("Valid integer operand")),
    }
}

pub fn parse_program(input: &str) -> Vec<Instruction> {
    let mut program: Vec<Instruction> = Vec::new();

    for line in input.lines() {
        let line = line.trim();
        if line.is_empty() {
            continue;
        }
        let parts: Vec<&str> = line.split_ascii_whitespace().collect();
        let inst = match parts[0] {
            "inp" => Instruction::Inp(parse_reg(parts[1])),
            "add" => Instruction::Add(parse_reg(parts[1]), parse_operand(parts[2])),
            "mul" => Instruction::Mul(parse_reg(parts[1]), parse_operand(parts[2])),
            "div" => Instruction::Div(parse_reg(parts[1]), parse_operand(parts[2])),
            "mod" => Instruction::Mod(parse_reg(parts[1]), parse_operand(parts[2])),
            "eql" => Instruction::Eql(parse_reg(parts[1]), parse_operand(parts[2])),
            other => panic!("Unknown instruction: {}", other),
        };
        program.push(inst);
    }

    program
}

pub fn run_alu(program: &[Instruction], inputs: &[i64]) -> [i64; 4] {
    let mut regs: [i64; 4] = [0; 4];
    let mut inp_idx: usize = 0;

    for &inst in program {
        match inst {
            Instruction::Inp(a) => {
                regs[a] = inputs[inp_idx];
                inp_idx += 1;
            }
            Instruction::Add(a, b) => {
                let val = match b {
                    Operand::Reg(r) => regs[r],
                    Operand::Val(v) => v,
                };
                regs[a] += val;
            }
            Instruction::Mul(a, b) => {
                let val = match b {
                    Operand::Reg(r) => regs[r],
                    Operand::Val(v) => v,
                };
                regs[a] *= val;
            }
            Instruction::Div(a, b) => {
                let val = match b {
                    Operand::Reg(r) => regs[r],
                    Operand::Val(v) => v,
                };
                assert_ne!(val, 0, "Division by zero in ALU");
                regs[a] /= val;
            }
            Instruction::Mod(a, b) => {
                let val = match b {
                    Operand::Reg(r) => regs[r],
                    Operand::Val(v) => v,
                };
                assert!(regs[a] >= 0 && val > 0, "Invalid mod operands in ALU");
                regs[a] %= val;
            }
            Instruction::Eql(a, b) => {
                let val = match b {
                    Operand::Reg(r) => regs[r],
                    Operand::Val(v) => v,
                };
                regs[a] = if regs[a] == val { 1 } else { 0 };
            }
        }
    }

    assert_eq!(inp_idx, inputs.len());
    regs
}

pub fn solve_monad(input: &str, find_max: bool) -> u64 {
    let program = parse_program(input);
    assert_eq!(program.len() % 18, 0);

    let num_blocks = program.len() / 18;
    assert_eq!(num_blocks % 2, 0);

    let mut stack: Vec<(usize, i64)> = Vec::new();
    let mut digits: Vec<i64> = vec![0; num_blocks];

    for idx in 0..num_blocks {
        let block = &program[idx * 18..(idx + 1) * 18];
        let div_z = match block[4] {
            Instruction::Div(3, Operand::Val(d)) => d,
            other => panic!("Expected 'div z <val>' at offset 4, got {:?}", other),
        };
        let add_x = match block[5] {
            Instruction::Add(1, Operand::Val(a)) => a,
            other => panic!("Expected 'add x <val>' at offset 5, got {:?}", other),
        };
        let add_y = match block[15] {
            Instruction::Add(2, Operand::Val(b)) => b,
            other => panic!("Expected 'add y <val>' at offset 15, got {:?}", other),
        };

        if div_z == 1 {
            stack.push((idx, add_y));
        } else if div_z == 26 {
            let (push_idx, push_add_y) = stack.pop().expect("Balanced MONAD push/pop blocks");
            let delta = push_add_y + add_x;
            let d_push = if find_max {
                (9 - delta).min(9)
            } else {
                (1 - delta).max(1)
            };
            digits[push_idx] = d_push;
            digits[idx] = d_push + delta;
        } else {
            panic!("Unexpected div_z value: {}", div_z);
        }
    }

    assert!(stack.is_empty());
    assert!(digits.iter().all(|&d| (1..=9).contains(&d)));

    let regs = run_alu(&program, &digits);
    assert_eq!(regs[3], 0, "ALU verification failed: z != 0");

    digits.iter().fold(0_u64, |acc, &d| acc * 10 + d as u64)
}

pub fn process_part1(input: &str) -> u64 {
    solve_monad(input, true)
}

pub fn process_part2(input: &str) -> u64 {
    solve_monad(input, false)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn alu_negate_example() {
        let prog = parse_program(
            "inp x
mul x -1",
        );
        assert_eq!(run_alu(&prog, &[5])[1], -5);
        assert_eq!(run_alu(&prog, &[-3])[1], 3);
    }

    #[test]
    fn alu_three_times_example() {
        let prog = parse_program(
            "inp z
inp x
mul z 3
eql z x",
        );
        assert_eq!(run_alu(&prog, &[4, 12])[3], 1);
        assert_eq!(run_alu(&prog, &[4, 11])[3], 0);
    }

    #[test]
    fn alu_binary_example() {
        let prog = parse_program(
            "inp w
add z w
mod z 2
div w 2
add y w
mod y 2
div w 2
add x w
mod x 2
div w 2
mod w 2",
        );
        for n in 0..16 {
            let regs = run_alu(&prog, &[n]);
            assert_eq!(regs, [(n >> 3) & 1, (n >> 2) & 1, (n >> 1) & 1, n & 1]);
        }
    }

    const MINI_MONAD: &str = "inp w
mul x 0
add x z
mod x 26
div z 1
add x 12
eql x w
eql x 0
mul y 0
add y 25
mul y x
add y 1
mul z y
mul y 0
add y w
add y 7
mul y x
add z y
inp w
mul x 0
add x z
mod x 26
div z 1
add x 12
eql x w
eql x 0
mul y 0
add y 25
mul y x
add y 1
mul z y
mul y 0
add y w
add y 11
mul y x
add z y
inp w
mul x 0
add x z
mod x 26
div z 26
add x -3
eql x w
eql x 0
mul y 0
add y 25
mul y x
add y 1
mul z y
mul y 0
add y w
add y 6
mul y x
add z y
inp w
mul x 0
add x z
mod x 26
div z 26
add x -11
eql x w
eql x 0
mul y 0
add y 25
mul y x
add y 1
mul z y
mul y 0
add y w
add y 5
mul y x
add z y";

    #[test]
    fn part1_mini_monad_example() {
        let prog = parse_program(MINI_MONAD);
        let mut brute_max: u64 = 0;
        for d0 in 1..=9 {
            for d1 in 1..=9 {
                for d2 in 1..=9 {
                    for d3 in 1..=9 {
                        if run_alu(&prog, &[d0, d1, d2, d3])[3] == 0 {
                            let val = (d0 * 1000 + d1 * 100 + d2 * 10 + d3) as u64;
                            if val > brute_max {
                                brute_max = val;
                            }
                        }
                    }
                }
            }
        }
        assert_eq!(process_part1(MINI_MONAD), brute_max);
    }

    #[test]
    fn part2_mini_monad_example() {
        let prog = parse_program(MINI_MONAD);
        let mut brute_min: u64 = u64::MAX;
        for d0 in 1..=9 {
            for d1 in 1..=9 {
                for d2 in 1..=9 {
                    for d3 in 1..=9 {
                        if run_alu(&prog, &[d0, d1, d2, d3])[3] == 0 {
                            let val = (d0 * 1000 + d1 * 100 + d2 * 10 + d3) as u64;
                            if val < brute_min {
                                brute_min = val;
                            }
                        }
                    }
                }
            }
        }
        assert_eq!(process_part2(MINI_MONAD), brute_min);
    }
}
