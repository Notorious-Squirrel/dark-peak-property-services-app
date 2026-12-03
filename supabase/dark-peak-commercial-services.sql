-- Publish commercial services for Dark Peak only; run after service-quote-requirements.sql.
BEGIN;
INSERT INTO public.services (business_id,category,name,description,price,price_type,requires_quote,active,sort_order)
SELECT b.id,'Commercial Property Maintenance',j.name,j.description,0,'survey',true,true,1000+j.ord
FROM public.businesses b CROSS JOIN (VALUES
('Commercial maintenance visit','General reactive maintenance and multiple minor repairs in one visit.',0),
('Planned maintenance visit','Scheduled inspection and agreed minor maintenance tasks.',1),
('Commercial door adjustment','Ease sticking doors and adjust suitable hinges and alignment.',2),
('Door handles, locks and latches','Repair or replace suitable commercial door ironmongery.',3),
('Door closer adjustment or replacement','Assess and repair suitable closers; fire doors subject to compatible specification.',4),
('Fire door inspection','Inspect existing fire doors and provide findings within agreed scope.',5),
('Fire door remedial works','Assess defects and quote for compatible remedial repairs.',6),
('Shopfront and entrance repairs','Minor joinery and non-structural entrance repairs.',7),
('Retail counter and display repairs','Repair timber counters, display units and fixtures.',8),
('Shelving and stockroom storage','Fit or repair suitable shelving and storage.',9),
('Office furniture assembly and repairs','Assemble or repair desks, cupboards and furniture.',10),
('Partition and wall repairs','Minor non-structural partition and wall damage repairs.',11),
('Skirting and trim repairs','Repair or replace damaged internal trims.',12),
('Flooring and threshold repairs','Assess loose flooring, trims and trip hazards.',13),
('Wall protection and corner guards','Fit suitable protective trims and guards.',14),
('Noticeboards and signage fitting','Install agreed non-electrical signs and noticeboards.',15),
('Washroom cubicle and lock repairs','Repair suitable cubicle doors, hinges and locks.',16),
('Washroom sealant renewal','Renew deteriorated sealant around suitable sanitary fittings.',17),
('Staff kitchen and kitchenette repairs','Repair cabinets, hinges, handles and worktops.',18),
('Minor decorating and making good','Touch up damaged finishes following agreed repairs.',19),
('Ceiling tile replacement','Replace suitable accessible non-asbestos ceiling tiles.',20),
('External gate and fence repairs','Minor repairs to gates, fences and associated fittings.',21),
('Gutter and drainage clearance','Assess safe access and clear accessible gutters and surface drainage.',22),
('Commercial snagging survey','Record defects and provide a prioritised list of recommended repairs.',23),
('Vacant unit turnaround','Assess and quote for minor repairs and preparation between occupancies.',24),
('Market stall and kiosk repairs','Repair suitable stall fittings, timber displays and storage.',25),
('Commercial seating and bench repairs','Repair suitable fixed seating and timber benches.',26),
('Access hatch and service boxing repairs','Repair suitable non-structural access panels and boxing; fire-rated assemblies assessed separately.',27)
) AS j(name,description,ord)
WHERE b.slug='dark-peak-property-services' AND NOT EXISTS (SELECT 1 FROM public.services s WHERE s.business_id=b.id AND lower(s.category)=lower('Commercial Property Maintenance') AND lower(s.name)=lower(j.name));
COMMIT;
