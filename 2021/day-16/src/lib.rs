#[derive(Debug, Clone, PartialEq, Eq)]
pub enum PacketPayload {
    Literal(u64),
    Operator(Vec<Packet>),
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Packet {
    pub version: u8,
    pub type_id: u8,
    pub payload: PacketPayload,
}

pub fn hex_to_bits(input: &str) -> Vec<u8> {
    let mut bits: Vec<u8> = Vec::with_capacity(input.trim().len() * 4);

    for c in input.trim().chars() {
        let nibble = c.to_digit(16).expect("Valid hex digit") as u8;
        bits.push((nibble >> 3) & 1);
        bits.push((nibble >> 2) & 1);
        bits.push((nibble >> 1) & 1);
        bits.push(nibble & 1);
    }

    bits
}

pub fn bits_to_u64(bits: &[u8]) -> u64 {
    bits.iter().fold(0, |acc, &b| (acc << 1) | (b as u64))
}

fn read_bits(bits: &[u8], pos: &mut usize, count: usize) -> u64 {
    let val = bits_to_u64(&bits[*pos..*pos + count]);
    *pos += count;
    val
}

pub fn parse_packet(bits: &[u8], pos: &mut usize) -> Packet {
    let version = read_bits(bits, pos, 3) as u8;
    let type_id = read_bits(bits, pos, 3) as u8;

    if type_id == 4 {
        let mut value: u64 = 0;
        let mut groups: usize = 0;

        loop {
            let cont = read_bits(bits, pos, 1);
            let group = read_bits(bits, pos, 4);
            groups += 1;
            assert!(groups <= 16);
            value = (value << 4) | group;
            if cont == 0 {
                break;
            }
        }

        Packet {
            version,
            type_id,
            payload: PacketPayload::Literal(value),
        }
    } else {
        let length_type_id = read_bits(bits, pos, 1);
        let mut subpackets: Vec<Packet> = Vec::new();

        if length_type_id == 0 {
            let total_bits = read_bits(bits, pos, 15) as usize;
            let target_pos = *pos + total_bits;
            while *pos < target_pos {
                subpackets.push(parse_packet(bits, pos));
            }
            assert_eq!(*pos, target_pos);
        } else {
            let num_subpackets = read_bits(bits, pos, 11) as usize;
            for _ in 0..num_subpackets {
                subpackets.push(parse_packet(bits, pos));
            }
        }

        Packet {
            version,
            type_id,
            payload: PacketPayload::Operator(subpackets),
        }
    }
}

pub fn version_sum(packet: &Packet) -> u64 {
    let sub_sum: u64 = match &packet.payload {
        PacketPayload::Literal(_) => 0,
        PacketPayload::Operator(subs) => subs.iter().map(version_sum).sum(),
    };

    packet.version as u64 + sub_sum
}

pub fn process_part1(input: &str) -> u64 {
    let bits = hex_to_bits(input);
    let mut pos: usize = 0;
    let packet = parse_packet(&bits, &mut pos);
    version_sum(&packet)
}

pub fn eval_packet(packet: &Packet) -> u64 {
    match &packet.payload {
        PacketPayload::Literal(val) => *val,
        PacketPayload::Operator(subs) => match packet.type_id {
            0 => subs.iter().map(eval_packet).sum(),
            1 => subs.iter().map(eval_packet).product(),
            2 => subs
                .iter()
                .map(eval_packet)
                .min()
                .expect("At least one sub-packet"),
            3 => subs
                .iter()
                .map(eval_packet)
                .max()
                .expect("At least one sub-packet"),
            5 => {
                assert_eq!(subs.len(), 2);
                if eval_packet(&subs[0]) > eval_packet(&subs[1]) {
                    1
                } else {
                    0
                }
            }
            6 => {
                assert_eq!(subs.len(), 2);
                if eval_packet(&subs[0]) < eval_packet(&subs[1]) {
                    1
                } else {
                    0
                }
            }
            7 => {
                assert_eq!(subs.len(), 2);
                if eval_packet(&subs[0]) == eval_packet(&subs[1]) {
                    1
                } else {
                    0
                }
            }
            _ => panic!("Unknown operator type_id: {}", packet.type_id),
        },
    }
}

pub fn process_part2(input: &str) -> u64 {
    let bits = hex_to_bits(input);
    let mut pos: usize = 0;
    let packet = parse_packet(&bits, &mut pos);
    eval_packet(&packet)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn literal_packet_example() {
        let bits = hex_to_bits("D2FE28");
        let mut pos = 0;
        let packet = parse_packet(&bits, &mut pos);
        assert_eq!(packet.version, 6);
        assert_eq!(packet.type_id, 4);
        assert_eq!(packet.payload, PacketPayload::Literal(2021));
        assert_eq!(process_part1("D2FE28"), 6);
    }

    #[test]
    fn operator_length_type_0_example() {
        let bits = hex_to_bits("38006F45291200");
        let mut pos = 0;
        let packet = parse_packet(&bits, &mut pos);
        assert_eq!(packet.version, 1);
        assert_eq!(packet.type_id, 6);
        match packet.payload {
            PacketPayload::Operator(subs) => {
                assert_eq!(subs.len(), 2);
                assert_eq!(subs[0].payload, PacketPayload::Literal(10));
                assert_eq!(subs[1].payload, PacketPayload::Literal(20));
            }
            _ => panic!("Expected operator packet"),
        }
    }

    #[test]
    fn operator_length_type_1_example() {
        let bits = hex_to_bits("EE00D40C823060");
        let mut pos = 0;
        let packet = parse_packet(&bits, &mut pos);
        assert_eq!(packet.version, 7);
        assert_eq!(packet.type_id, 3);
        match packet.payload {
            PacketPayload::Operator(subs) => {
                assert_eq!(subs.len(), 3);
                assert_eq!(subs[0].payload, PacketPayload::Literal(1));
                assert_eq!(subs[1].payload, PacketPayload::Literal(2));
                assert_eq!(subs[2].payload, PacketPayload::Literal(3));
            }
            _ => panic!("Expected operator packet"),
        }
    }

    #[test]
    fn part1a_example() {
        let result = process_part1("8A004A801A8002F478");
        assert_eq!(result, 16);
    }

    #[test]
    fn part1b_example() {
        let result = process_part1("620080001611562C8802118E34");
        assert_eq!(result, 12);
    }

    #[test]
    fn part1c_example() {
        let result = process_part1("C0015000016115A2E0802F182340");
        assert_eq!(result, 23);
    }

    #[test]
    fn part1d_example() {
        let result = process_part1("A0016C880162017C3686B18A3D4780");
        assert_eq!(result, 31);
    }

    #[test]
    fn part2a_example() {
        let result = process_part2("C200B40A82");
        assert_eq!(result, 3);
    }

    #[test]
    fn part2b_example() {
        let result = process_part2("04005AC33890");
        assert_eq!(result, 54);
    }

    #[test]
    fn part2c_example() {
        let result = process_part2("880086C3E88112");
        assert_eq!(result, 7);
    }

    #[test]
    fn part2d_example() {
        let result = process_part2("CE00C43D881120");
        assert_eq!(result, 9);
    }

    #[test]
    fn part2e_example() {
        let result = process_part2("D8005AC2A8F0");
        assert_eq!(result, 1);
    }

    #[test]
    fn part2f_example() {
        let result = process_part2("F600BC2D8F");
        assert_eq!(result, 0);
    }

    #[test]
    fn part2g_example() {
        let result = process_part2("9C005AC2F8F0");
        assert_eq!(result, 0);
    }

    #[test]
    fn part2h_example() {
        let result = process_part2("9C0141080250320F1802104A08");
        assert_eq!(result, 1);
    }
}
