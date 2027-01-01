/// Public room data returned by the StarJoy party-room API.
class PartyRoom {
  const PartyRoom({
    required this.id,
    required this.name,
    required this.memberCount,
    required this.capacity,
    required this.isPublic,
    required this.status,
    this.ownerId,
    this.ownerDisplayName,
  });

  final String id;
  final String name;
  final int memberCount;
  final int capacity;
  final bool isPublic;
  final String status;
  final String? ownerId;
  final String? ownerDisplayName;

  factory PartyRoom.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final memberCount = json['member_count'];
    final capacity = json['capacity'];
    final isPublic = json['is_public'];
    final status = json['status'];
    final owner = json['owner'];

    if (id is! String ||
        name is! String ||
        memberCount is! int ||
        capacity is! int ||
        isPublic is! bool ||
        status is! String) {
      throw const FormatException('語音房資料缺少必要欄位');
    }

    String? ownerId;
    String? ownerDisplayName;
    if (owner is Map<String, dynamic>) {
      ownerId = owner['id'] is String ? owner['id'] as String : null;
      ownerDisplayName = owner['display_name'] is String
          ? owner['display_name'] as String
          : null;
    }

    return PartyRoom(
      id: id,
      name: name,
      memberCount: memberCount,
      capacity: capacity,
      isPublic: isPublic,
      status: status,
      ownerId: ownerId,
      ownerDisplayName: ownerDisplayName,
    );
  }
}

/// The current player's seat and role after joining or creating a room.
class PartyRoomMembership {
  const PartyRoomMembership({
    required this.roomId,
    required this.seatNumber,
    required this.role,
  });

  final String roomId;
  final int seatNumber;
  final String role;

  factory PartyRoomMembership.fromJson(Map<String, dynamic> json) {
    final roomId = json['room_id'];
    final seatNumber = json['seat_no'];
    final role = json['role'];
    if (roomId is! String || seatNumber is! int || role is! String) {
      throw const FormatException('語音房加入資料格式不正確');
    }
    return PartyRoomMembership(
      roomId: roomId,
      seatNumber: seatNumber,
      role: role,
    );
  }
}


/// Full room snapshot returned after opening a room.
class PartyRoomDetails {
  const PartyRoomDetails({
    required this.room,
    required this.members,
    this.myMembership,
  });

  final PartyRoom room;
  final List<PartyRoomMember> members;
  final PartyRoomMembership? myMembership;

  factory PartyRoomDetails.fromJson(Map<String, dynamic> json) {
    final roomJson = json['room'];
    final membersJson = json['members'];
    final membershipJson = json['my_membership'];
    if (roomJson is! Map<String, dynamic> || membersJson is! List) {
      throw const FormatException('房間詳細資料格式不正確');
    }

    final membership = membershipJson == null
        ? null
        : membershipJson is Map<String, dynamic>
            ? PartyRoomMembership(
                roomId: roomJson['id'] as String,
                seatNumber: membershipJson['seat_no'] as int,
                role: membershipJson['role'] as String,
              )
            : throw const FormatException('玩家席位資料格式不正確');

    return PartyRoomDetails(
      room: PartyRoom.fromJson(roomJson),
      members: membersJson.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('房間成員資料格式不正確');
        }
        return PartyRoomMember.fromJson(item);
      }).toList(growable: false),
      myMembership: membership,
    );
  }
}

/// A member currently occupying a room seat.
class PartyRoomMember {
  const PartyRoomMember({
    required this.userId,
    required this.displayName,
    required this.seatNumber,
    required this.role,
    this.avatarUrl,
  });

  final String userId;
  final String displayName;
  final int seatNumber;
  final String role;
  final String? avatarUrl;

  factory PartyRoomMember.fromJson(Map<String, dynamic> json) {
    final userId = json['user_id'];
    final displayName = json['display_name'];
    final seatNumber = json['seat_no'];
    final role = json['role'];
    if (userId is! String ||
        displayName is! String ||
        seatNumber is! int ||
        role is! String) {
      throw const FormatException('房間成員資料缺少必要欄位');
    }
    return PartyRoomMember(
      userId: userId,
      displayName: displayName,
      seatNumber: seatNumber,
      role: role,
      avatarUrl: json['avatar_url'] is String
          ? json['avatar_url'] as String
          : null,
    );
  }
}
