class Profile {
  final String id;
  final String fullName;
  final String phoneNumber;
  final String userType; // 'passenger' or 'driver'
  final double rating;
  final DateTime? createdAt;

  Profile({
    required this.id,
    required this.fullName,
    required this.phoneNumber,
    required this.userType,
    this.rating = 5.0,
    this.createdAt,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'],
      fullName: json['full_name'],
      phoneNumber: json['phone_number'],
      userType: json['user_type'],
      rating: (json['rating'] ?? 5.0).toDouble(),
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'phone_number': phoneNumber,
      'user_type': userType,
      'rating': rating,
    };
  }
}

class Vehicle {
  final String id;
  final String driverId;
  final String plateNumber;
  final String? vehicleColor;
  final String vehicleModel;
  final int capacity;
  final bool isActive;

  Vehicle({
    required this.id,
    required this.driverId,
    required this.plateNumber,
    this.vehicleColor,
    required this.vehicleModel,
    this.capacity = 4,
    this.isActive = false,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: json['id'],
      driverId: json['driver_id'],
      plateNumber: json['plate_number'],
      vehicleColor: json['vehicle_color'],
      vehicleModel: json['vehicle_model'],
      capacity: json['capacity'] ?? 4,
      isActive: json['is_active'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'driver_id': driverId,
      'plate_number': plateNumber,
      'vehicle_color': vehicleColor,
      'vehicle_model': vehicleModel,
      'capacity': capacity,
      'is_active': isActive,
    };
  }
}

class Ride {
  final String id;
  final String passengerId;
  final String? driverId;
  final String pickupLocation;
  final String dropoffLocation;
  final double pickupLat;
  final double pickupLng;
  final double dropoffLat;
  final double dropoffLng;
  final String status; // pending, accepted, in_progress, completed, cancelled
  final double price;
  final String rideType; // now, scheduled, carpool
  final DateTime? scheduledTime;
  final DateTime? createdAt;

  Ride({
    required this.id,
    required this.passengerId,
    this.driverId,
    required this.pickupLocation,
    required this.dropoffLocation,
    required this.pickupLat,
    required this.pickupLng,
    required this.dropoffLat,
    required this.dropoffLng,
    this.status = 'pending',
    required this.price,
    this.rideType = 'now',
    this.scheduledTime,
    this.createdAt,
  });

  factory Ride.fromJson(Map<String, dynamic> json) {
    return Ride(
      id: json['id'],
      passengerId: json['passenger_id'],
      driverId: json['driver_id'],
      pickupLocation: json['pickup_location'],
      dropoffLocation: json['dropoff_location'],
      pickupLat: (json['pickup_lat']).toDouble(),
      pickupLng: (json['pickup_lng']).toDouble(),
      dropoffLat: (json['dropoff_lat']).toDouble(),
      dropoffLng: (json['dropoff_lng']).toDouble(),
      status: json['status'] ?? 'pending',
      price: (json['price']).toDouble(),
      rideType: json['ride_type'] ?? 'now',
      scheduledTime: json['scheduled_time'] != null ? DateTime.parse(json['scheduled_time']) : null,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'passenger_id': passengerId,
      'driver_id': driverId,
      'pickup_location': pickupLocation,
      'dropoff_location': dropoffLocation,
      'pickup_lat': pickupLat,
      'pickup_lng': pickupLng,
      'dropoff_lat': dropoffLat,
      'dropoff_lng': dropoffLng,
      'status': status,
      'price': price,
      'ride_type': rideType,
      'scheduled_time': scheduledTime?.toIso8601String(),
    };
  }
}

class Wallet {
  final String id;
  final String userId;
  final double balance;
  final DateTime? lastUpdated;

  Wallet({
    required this.id,
    required this.userId,
    this.balance = 0.0,
    this.lastUpdated,
  });

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(
      id: json['id'],
      userId: json['user_id'],
      balance: (json['balance'] ?? 0.0).toDouble(),
      lastUpdated: json['last_updated'] != null ? DateTime.parse(json['last_updated']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'balance': balance,
    };
  }
}