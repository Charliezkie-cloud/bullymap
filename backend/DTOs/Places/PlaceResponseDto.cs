namespace backend.DTOs.Places
{
  public class PlaceResponseDto
  {
    public Guid PublicId { get; set; }
    public Guid? OwnerUserId { get; set; }
    public string CategoryCode { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public decimal Latitude { get; set; }
    public decimal Longitude { get; set; }
    public string? LogoUrl { get; set; }
    public string? Address { get; set; }
    public string? Phone { get; set; }
    public string? Email { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }

    internal string? LogoKey { get; set; }
  }
}
