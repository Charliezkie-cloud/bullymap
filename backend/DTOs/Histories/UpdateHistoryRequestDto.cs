namespace backend.DTOs.Histories
{
  public class UpdateHistoryRequestDto
  {
    public DateTime? FirstViewedAt { get; set; }
    public DateTime? LastViewedAt { get; set; }
    public int? ViewCount { get; set; }
    public bool? IsDeleted { get; set; }
  }
}
