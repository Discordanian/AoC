use std::collections::HashMap;

pub fn parse_input(input: &str) -> (u32, u32) {
    let positions: Vec<u32> = input
        .lines()
        .map(|line| line.trim())
        .filter(|line| !line.is_empty())
        .map(|line| {
            line.split(": ")
                .nth(1)
                .expect("Starting position after ': '")
                .parse::<u32>()
                .expect("Valid starting position integer")
        })
        .collect();

    assert_eq!(positions.len(), 2);
    assert!((1..=10).contains(&positions[0]));
    assert!((1..=10).contains(&positions[1]));
    (positions[0], positions[1])
}

pub fn advance_pos(pos: u32, steps: u32) -> u32 {
    ((pos - 1 + steps) % 10) + 1
}

fn roll_die(die_next: &mut u32, roll_count: &mut u64) -> u32 {
    let val = *die_next;
    *die_next = (*die_next % 100) + 1;
    *roll_count += 1;
    val
}

pub fn process_part1(input: &str) -> u64 {
    let (p1, p2) = parse_input(input);
    let mut positions: [u32; 2] = [p1, p2];
    let mut scores: [u64; 2] = [0, 0];
    let mut die_next: u32 = 1;
    let mut roll_count: u64 = 0;
    let mut turn: usize = 0;

    loop {
        let steps = roll_die(&mut die_next, &mut roll_count)
            + roll_die(&mut die_next, &mut roll_count)
            + roll_die(&mut die_next, &mut roll_count);
        positions[turn] = advance_pos(positions[turn], steps);
        scores[turn] += positions[turn] as u64;

        if scores[turn] >= 1000 {
            return scores[1 - turn] * roll_count;
        }
        turn = 1 - turn;
    }
}

pub fn count_quantum_wins(
    cur_pos: u32,
    other_pos: u32,
    cur_score: u32,
    other_score: u32,
    memo: &mut HashMap<(u32, u32, u32, u32), (u64, u64)>,
) -> (u64, u64) {
    let key = (cur_pos, other_pos, cur_score, other_score);
    if let Some(&cached) = memo.get(&key) {
        return cached;
    }

    const DIRAC_ROLLS: [(u32, u64); 7] = [
        (3, 1),
        (4, 3),
        (5, 6),
        (6, 7),
        (7, 6),
        (8, 3),
        (9, 1),
    ];

    let mut cur_wins: u64 = 0;
    let mut other_wins: u64 = 0;

    for (steps, freq) in DIRAC_ROLLS {
        let next_pos = advance_pos(cur_pos, steps);
        let next_score = cur_score + next_pos;
        if next_score >= 21 {
            cur_wins += freq;
        } else {
            let (sub_other, sub_cur) =
                count_quantum_wins(other_pos, next_pos, other_score, next_score, memo);
            cur_wins += sub_cur * freq;
            other_wins += sub_other * freq;
        }
    }

    memo.insert(key, (cur_wins, other_wins));
    (cur_wins, other_wins)
}

pub fn process_part2(input: &str) -> u64 {
    let (p1, p2) = parse_input(input);
    let mut memo: HashMap<(u32, u32, u32, u32), (u64, u64)> = HashMap::new();
    let (w1, w2) = count_quantum_wins(p1, p2, 0, 0, &mut memo);
    w1.max(w2)
}

#[cfg(test)]
mod tests {
    use super::*;

    const INPUT: &str = "Player 1 starting position: 4
Player 2 starting position: 8";

    #[test]
    fn advance_pos_example() {
        assert_eq!(advance_pos(7, 5), 2);
        assert_eq!(advance_pos(4, 6), 10);
        assert_eq!(advance_pos(8, 15), 3);
    }

    #[test]
    fn part1_example() {
        let result = process_part1(INPUT);
        assert_eq!(result, 739_785);
    }

    #[test]
    fn part2_example() {
        let mut memo: HashMap<(u32, u32, u32, u32), (u64, u64)> = HashMap::new();
        let (w1, w2) = count_quantum_wins(4, 8, 0, 0, &mut memo);
        assert_eq!(w1, 444_356_092_776_315);
        assert_eq!(w2, 341_960_390_180_808);

        let result = process_part2(INPUT);
        assert_eq!(result, 444_356_092_776_315);
    }
}
