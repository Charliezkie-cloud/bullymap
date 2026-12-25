namespace backend.Models
{
  public class PlaceSubmission
  {
    public long Id { get; set; }
    public Guid PublicId { get; set; }
    public long? PlaceId { get; set; }
    public bool IsNewListing { get; set; }
    public long SubmittedByUserId { get; set; }
    public long? ReviewedByUserId { get; set; }
    public int CategoryId { get; set; }
    public string Name { get; set; } = string.Empty;
    public decimal Latitude { get; set; }
    public decimal Longitude { get; set; }
    public string? LogoKey { get; set; }
    public string? Address { get; set; }
    public string? Phone { get; set; }
    public string? Email { get; set; }
    public PlaceSubmissionStatus Status { get; set; } = PlaceSubmissionStatus.Pending;
    public DateTime? ReviewedAt { get; set; }
    public string? RejectionReason { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
    public byte[] RowVersion { get; set; } = [];

    public Place? Place { get; set; }
    public User SubmittedByUser { get; set; } = null!;
    public User? ReviewedByUser { get; set; }
    public Category Category { get; set; } = null!;
  }
}
