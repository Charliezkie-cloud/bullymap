namespace backend.DTOs.Auth
{
  public class AuthUserDto
  {
    public Guid Id { get; set; }
    public string? Email { get; set; }
    public string? Role { get; set; }
    public AuthProfileDto? Profile { get; set; }
  }
}
