# Request to Microchip for reliability and qualification data (draft, not sent)

Status: draft. Brian will send it. Update this line with the date sent and the case number or contact.

## How to send

No published email address for this request was found. Use one of these routes:

1. Open a case in the Microchip Technical Support Portal: https://www.microchip.com/clientsupport
2. Contact the Microchip sales representative or field applications engineer. Qualification reports usually need an NDA, so this route is often faster. Sandia procurement may already have an account contact. Sales offices: https://microchip.com/about-us/contact-us
3. Use the live chat on the SiC MOSFET product page to get the name of the SiC contact: https://www.microchip.com/en-us/products/power-management/silicon-carbide-sic-devices-and-power-modules/sic-discretes/mosfets

Before sending, check whether Sandia allows naming the DOE Office of Electricity as the sponsor, and whether vendor NDAs must go through procurement.

## Draft

**Subject:** Request for reliability and qualification data, MSC080SMB120B4N SiC MOSFET

Dear Microchip SiC team,

I lead the Power Electronics Reliability Laboratory at Sandia National Laboratories. We are starting an accelerated aging study of the MSC080SMB120B4N in an H-bridge test setup. The DOE Office of Electricity funds the work.

The study uses your SPICE model of the MSC080SMB120B4, and we will track device drift with periodic curve-tracer readouts. To set up our degradation models, we request the following data for this part, or for the same die technology:

1. Qualification results for HTGB at positive and negative gate bias. Please include the stress conditions, the duration, the ΔV<sub>GS(th)</sub> distribution and the V<sub>th</sub> readout procedure (preconditioning and readout delay).
2. HTRB and H3TRB results, including ΔV<sub>GS(th)</sub>, I<sub>DSS</sub> and I<sub>GSS</sub> drift.
3. Body-diode stress results (bipolar degradation), including the current density, the duration and the ΔV<sub>SD</sub> and ΔR<sub>DS(on)</sub> results.
4. Any dynamic gate stress (AQG 324 DGS or JEP195 gate switching stress) or dynamic reverse bias data.
5. The three CoolCAD neutron test reports that application note AN4589 lists as available on request.
6. Device data that the datasheet does not give: the active die area, the V<sub>GS(th)</sub> temperature coefficient, and the temperature range over which the SPICE model is validated.

We can sign a nondisclosure agreement if the data require one. If another contact handles these requests, please forward this message or send me the name of that person.

Thank you for your help.

Best regards,
Brian Rummel
Power Electronics Reliability Laboratory
Sandia National Laboratories
(phone and email)
