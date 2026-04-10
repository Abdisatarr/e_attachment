class EmailGenerator {
  static String fromRegNumber(String reg) {
    if (reg.isEmpty) return "";

    // Normalize
    reg = reg.trim().toLowerCase();

    // Split by "/"
    final parts = reg.split("/");

    // Last part is the student number
    final lastPart = parts.isNotEmpty ? parts.last : "";

    return "$lastPart@students.umma.ac.ke";
  }
}

