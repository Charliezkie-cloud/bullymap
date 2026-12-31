namespace backend.DTOs.Profiles
{
  public class UpdatePasswordRequestDto
  {
    public string? CurrentPassword { get; set; }
    public string? NewPassword { get; set; }
    public string? ConfirmPassword { get; set; }
  }
}
