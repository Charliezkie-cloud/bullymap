namespace backend.DTOs.Auth
{
  public class AuthResponseDto
  {
    public string? AccessToken { get; set; }
    public string? TokenType { get; set; }
    public DateTime ExpiresAt { get; set; }
    public AuthUserDto? User { get; set; }
  }
}
