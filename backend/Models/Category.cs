namespace backend.Models
{
  public class Category
  {
    public int Id { get; set; }
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string? IconKey { get; set; }
    public int SortOrder { get; set; }
    public bool IsActive { get; set; } = true;
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
    public byte[] RowVersion { get; set; } = [];

    public ICollection<Place> Places { get; set; } = new List<Place>();
    public ICollection<PlaceSubmission> PlaceSubmissions { get; set; } = new List<PlaceSubmission>();
  }
}
