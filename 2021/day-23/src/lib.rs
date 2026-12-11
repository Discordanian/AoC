use std::cmp::Reverse;
use std::collections::{BinaryHeap, HashMap};

const ROOM_X: [usize; 4] = [2, 4, 6, 8];

fn step_energy(pod: u8) -> u32 {
    const COSTS: [u32; 5] = [0, 1, 10, 100, 1000];
    COSTS[pod as usize]
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct State<const N: usize> {
    pub hallway: [u8; 11],
    pub rooms: [[u8; N]; 4],
}

pub fn parse_burrow<const N: usize>(input: &str) -> State<N> {
    let pods: Vec<u8> = input
        .chars()
        .filter_map(|c| match c {
            'A' => Some(1),
            'B' => Some(2),
            'C' => Some(3),
            'D' => Some(4),
            _ => None,
        })
        .collect();

    assert_eq!(pods.len(), 4 * N);

    let mut rooms: [[u8; N]; 4] = [[0; N]; 4];
    for depth in 0..N {
        for col in 0..4 {
            rooms[col][depth] = pods[depth * 4 + col];
        }
    }

    State {
        hallway: [0; 11],
        rooms,
    }
}

impl<const N: usize> State<N> {
    pub fn is_goal(&self) -> bool {
        if self.hallway != [0; 11] {
            return false;
        }
        for r in 0..4 {
            let expected = (r + 1) as u8;
            if self.rooms[r].iter().any(|&x| x != expected) {
                return false;
            }
        }
        true
    }

    pub fn forced_hallway_move(&self) -> Option<(State<N>, u32)> {
        for h in 0..11 {
            let pod = self.hallway[h];
            if pod == 0 {
                continue;
            }
            let dest = (pod - 1) as usize;
            if self.rooms[dest].iter().any(|&x| x != 0 && x != pod) {
                continue;
            }

            let target_x = ROOM_X[dest];
            let path_clear = if h < target_x {
                self.hallway[(h + 1)..=target_x].iter().all(|&x| x == 0)
            } else {
                self.hallway[target_x..h].iter().all(|&x| x == 0)
            };
            if !path_clear {
                continue;
            }

            let d_target = (0..N)
                .rev()
                .find(|&d| self.rooms[dest][d] == 0)
                .expect("Destination room has space");
            let mut next = *self;
            next.hallway[h] = 0;
            next.rooms[dest][d_target] = pod;
            let steps = (h.abs_diff(target_x) + d_target + 1) as u32;
            return Some((next, steps * step_energy(pod)));
        }
        None
    }

    pub fn room_to_hallway_moves(&self, out: &mut Vec<(State<N>, u32)>) {
        out.clear();

        for r in 0..4 {
            let Some(d_top) = (0..N).find(|&d| self.rooms[r][d] != 0) else {
                continue;
            };
            let target_pod = (r + 1) as u8;
            if self.rooms[r][d_top..N].iter().all(|&x| x == target_pod) {
                continue;
            }

            let pod = self.rooms[r][d_top];
            let start_x = ROOM_X[r];

            for h in (0..start_x).rev() {
                if self.hallway[h] != 0 {
                    break;
                }
                if !matches!(h, 2 | 4 | 6 | 8) {
                    let mut next = *self;
                    next.rooms[r][d_top] = 0;
                    next.hallway[h] = pod;
                    let steps = (start_x - h + d_top + 1) as u32;
                    out.push((next, steps * step_energy(pod)));
                }
            }

            for h in (start_x + 1)..11 {
                if self.hallway[h] != 0 {
                    break;
                }
                if !matches!(h, 2 | 4 | 6 | 8) {
                    let mut next = *self;
                    next.rooms[r][d_top] = 0;
                    next.hallway[h] = pod;
                    let steps = (h - start_x + d_top + 1) as u32;
                    out.push((next, steps * step_energy(pod)));
                }
            }
        }
    }
}

pub fn solve_burrow<const N: usize>(start: State<N>) -> u32 {
    let mut heap: BinaryHeap<Reverse<(u32, State<N>)>> = BinaryHeap::new();
    let mut best: HashMap<State<N>, u32> = HashMap::new();
    let mut moves: Vec<(State<N>, u32)> = Vec::with_capacity(28);

    best.insert(start, 0);
    heap.push(Reverse((0, start)));

    while let Some(Reverse((cost, state))) = heap.pop() {
        if cost > *best.get(&state).unwrap_or(&u32::MAX) {
            continue;
        }
        if state.is_goal() {
            return cost;
        }

        if let Some((next, move_cost)) = state.forced_hallway_move() {
            let next_cost = cost + move_cost;
            if next_cost < *best.get(&next).unwrap_or(&u32::MAX) {
                best.insert(next, next_cost);
                heap.push(Reverse((next_cost, next)));
            }
            continue;
        }

        state.room_to_hallway_moves(&mut moves);
        for &(next, move_cost) in &moves {
            let next_cost = cost + move_cost;
            if next_cost < *best.get(&next).unwrap_or(&u32::MAX) {
                best.insert(next, next_cost);
                heap.push(Reverse((next_cost, next)));
            }
        }
    }

    panic!("No solution found for burrow");
}

pub fn process_part1(input: &str) -> u32 {
    let start = parse_burrow::<2>(input);
    solve_burrow(start)
}

pub fn unfold_burrow(folded: State<2>) -> State<4> {
    const INSERT_ROW1: [u8; 4] = [4, 3, 2, 1]; // D, C, B, A
    const INSERT_ROW2: [u8; 4] = [4, 2, 1, 3]; // D, B, A, C

    let mut rooms: [[u8; 4]; 4] = [[0; 4]; 4];
    for col in 0..4 {
        rooms[col] = [
            folded.rooms[col][0],
            INSERT_ROW1[col],
            INSERT_ROW2[col],
            folded.rooms[col][1],
        ];
    }

    State {
        hallway: [0; 11],
        rooms,
    }
}

pub fn process_part2(input: &str) -> u32 {
    let folded = parse_burrow::<2>(input);
    let start = unfold_burrow(folded);
    solve_burrow(start)
}

#[cfg(test)]
mod tests {
    use super::*;

    const INPUT: &str = "#############
#...........#
###B#C#B#D###
  #A#D#C#A#
  #########";

    #[test]
    fn part1_example() {
        let result = process_part1(INPUT);
        assert_eq!(result, 12_521);
    }

    #[test]
    fn part2_example() {
        let result = process_part2(INPUT);
        assert_eq!(result, 44_169);
    }
}
