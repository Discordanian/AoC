#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Board {
    pub cells: [[u32; 5]; 5],
    pub marked: [[bool; 5]; 5],
}

impl Board {
    pub fn mark(&mut self, num: u32) {
        for r in 0..5 {
            for c in 0..5 {
                if self.cells[r][c] == num {
                    self.marked[r][c] = true;
                }
            }
        }
    }

    pub fn has_won(&self) -> bool {
        let row_won = (0..5).any(|r| (0..5).all(|c| self.marked[r][c]));
        let col_won = (0..5).any(|c| (0..5).all(|r| self.marked[r][c]));
        row_won || col_won
    }

    pub fn unmarked_sum(&self) -> u32 {
        let mut sum: u32 = 0;
        for r in 0..5 {
            for c in 0..5 {
                if !self.marked[r][c] {
                    sum += self.cells[r][c];
                }
            }
        }
        sum
    }
}

pub fn parse_input(input: &str) -> (Vec<u32>, Vec<Board>) {
    let blocks: Vec<&str> = input.trim().split("\n\n").collect();
    assert!(blocks.len() >= 2);

    let draws: Vec<u32> = blocks[0]
        .trim()
        .split(',')
        .map(|s| s.parse::<u32>().expect("Valid draw number"))
        .collect();

    let mut boards: Vec<Board> = Vec::new();
    for block in &blocks[1..] {
        let mut cells: [[u32; 5]; 5] = [[0; 5]; 5];
        for (r, line) in block
            .lines()
            .map(|l| l.trim())
            .filter(|l| !l.is_empty())
            .enumerate()
        {
            let nums: Vec<u32> = line
                .split_ascii_whitespace()
                .map(|s| s.parse::<u32>().expect("Valid board number"))
                .collect();
            assert_eq!(nums.len(), 5);
            for c in 0..5 {
                cells[r][c] = nums[c];
            }
        }
        boards.push(Board {
            cells,
            marked: [[false; 5]; 5],
        });
    }

    (draws, boards)
}

pub fn process_part1(input: &str) -> u32 {
    let (draws, mut boards) = parse_input(input);

    for draw in draws {
        for board in &mut boards {
            board.mark(draw);
            if board.has_won() {
                return board.unmarked_sum() * draw;
            }
        }
    }

    panic!("No winning bingo board found");
}

pub fn process_part2(input: &str) -> u32 {
    let (draws, mut boards) = parse_input(input);
    let mut won: Vec<bool> = vec![false; boards.len()];
    let mut last_score: Option<u32> = None;

    for draw in draws {
        for (idx, board) in boards.iter_mut().enumerate() {
            if !won[idx] {
                board.mark(draw);
                if board.has_won() {
                    won[idx] = true;
                    last_score = Some(board.unmarked_sum() * draw);
                }
            }
        }
    }

    last_score.expect("At least one winning bingo board")
}

#[cfg(test)]
mod tests {
    use super::*;

    const INPUT: &str = "7,4,9,5,11,17,23,2,0,14,21,24,10,16,13,6,15,25,12,22,18,20,8,19,3,26,1

22 13 17 11  0
 8  2 23  4 24
21  9 14 16  7
 6 10  3 18  5
 1 12 20 15 19

 3 15  0  2 22
 9 18 13 17  5
19  8  7 25 23
20 11 10 24  4
14 21 16 12  6

14 21 17 24  4
10 16 15  9 19
18  8 23 26 20
22 11 13  6  5
 2  0 12  3  7";

    #[test]
    fn part1_example() {
        let result = process_part1(INPUT);
        assert_eq!(result, 4512);
    }

    #[test]
    fn part2_example() {
        let result = process_part2(INPUT);
        assert_eq!(result, 1924);
    }
}
