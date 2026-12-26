namespace backend.DTOs.PlaceSubmissions
{
  public class PlaceSubmissionResponseDto
  {
    public Guid PublicId { get; set; }
    public Guid? PlacePublicId { get; set; }
    public Guid SubmittedByUserId { get; set; }
    public string CategoryCode { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public decimal Latitude { get; set; }
    public decimal Longitude { get; set; }
    public string? LogoUrl { get; set; }
    public string? Address { get; set; }
    public string? Phone { get; set; }
    public string? Email { get; set; }
    public string Status { get; set; } = string.Empty;
    public Guid? ReviewedByUserId { get; set; }
    public DateTime? ReviewedAt { get; set; }
    public string? RejectionReason { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }

    internal string? LogoKey { get; set; }
  }
}
